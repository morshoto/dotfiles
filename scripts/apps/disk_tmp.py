"""Preview or remove inactive macOS temporary entries owned by this user."""

import argparse
import os
import re
import shutil
import stat
import subprocess
import sys
import time
from pathlib import Path


def active_names():
    # Include open files, working directories, executables and command arguments.
    files = subprocess.check_output(["/usr/sbin/lsof", "-nP", "-F0n"])
    commands = subprocess.check_output(["/bin/ps", "-axww", "-o", "command="])
    if b"n/" not in files or not commands.strip():
        raise RuntimeError("Cannot establish process activity")
    paths = [field[1:] for field in files.split(b"\0") if field.startswith(b"n/")]
    paths.extend(re.findall(rb"/(?:private/)?tmp/[^\s]+", commands))
    names = set()
    for path in paths:
        match = re.match(rb"/(?:private/)?tmp/([^/]+)", path)
        if match:
            name = os.fsdecode(match[1])
            names.add(name)
            names.add(name.rstrip(";,|&)'\""))
    return names


def git(repo, *args):
    return subprocess.check_output(
        ["git", "--no-optional-locks", "-C", repo, "-c", "core.fsmonitor=false", *args]
    )


def worktrees(root, repo):
    if repo is None:
        return set()
    result = set()
    records = git(repo, "worktree", "list", "--porcelain", "-z").split(b"\0\0")
    for record in records[1:]:  # Never remove the main checkout.
        fields = record.split(b"\0")
        if not fields[0].startswith(b"worktree ") or any(
            f.startswith((b"locked", b"prunable")) for f in fields
        ):
            continue
        path = Path(os.fsdecode(fields[0][9:]))
        if path.is_relative_to(root) and path != root and path.resolve() == path:
            result.add(path)
    return result


def eligible(path, cutoff, device, checkout=False):
    """Reject the whole tree if any child needs protection. Never follow links."""
    info = path.lstat()
    if info.st_uid != os.getuid() or info.st_dev != device or info.st_mtime >= cutoff:
        return False
    if not (stat.S_ISREG(info.st_mode) or stat.S_ISDIR(info.st_mode)):
        return False
    if not info.st_mode & stat.S_IWUSR or path.name == ".git":
        return False
    if stat.S_ISDIR(info.st_mode):
        if (path / "HEAD").is_file() and (path / "objects").is_dir():
            return False  # Bare repository.
        with os.scandir(path) as entries:
            for entry in entries:
                if checkout and entry.name == ".git" and entry.is_file(follow_symlinks=False):
                    continue
                if entry.is_symlink():  # rmtree unlinks the link only.
                    link = entry.stat(follow_symlinks=False)
                    if entry.name == ".git" or link.st_uid != os.getuid() or link.st_mtime >= cutoff:
                        return False
                    continue
                if not eligible(Path(entry.path), cutoff, device):
                    return False
    return True


def clean_checkout(repo, path):
    if not (path / ".git").is_file() or (path / ".git").is_symlink():
        return False
    if git(path, "rev-parse", "--path-format=absolute", "--git-common-dir") != git(
        repo, "rev-parse", "--path-format=absolute", "--git-common-dir"
    ):
        return False
    return not git(path, "status", "--porcelain", "--untracked-files=normal") and bool(
        git(path, "for-each-ref", "--contains=HEAD", "--count=1",
            "refs/heads", "refs/remotes", "refs/tags")
    )


def cleanup(root, age, apply, repo, active=active_names):
    if os.getuid() == 0 or root.is_symlink() or not shutil.rmtree.avoids_symlink_attacks:
        raise RuntimeError("Requires a non-root user and safe directory traversal")
    device = root.stat().st_dev
    cutoff = time.time() - age
    before = shutil.disk_usage(root).free
    busy = active()
    trees = worktrees(root, repo)
    parents = {p.relative_to(root).parts[0] for p in trees}
    candidates = [p for p in root.iterdir() if p.name not in parents] + sorted(trees)
    pending = []
    errors = 0
    for path in candidates:
        top = path.relative_to(root).parts[0]
        if top in busy or top.startswith(("codex-daemon-", "tmux-", "codex-browser-use")):
            continue
        try:
            info = path.lstat()
            if not eligible(path, cutoff, device, path in trees):
                continue
            if path in trees and not clean_checkout(repo, path):
                continue
            pending.append((path, top, info.st_ino, info.st_mtime_ns))
            if not apply:
                print("Worktree" if path in trees else "Temporary", repr(str(path)))
        except (OSError, subprocess.CalledProcessError) as exc:
            print(f"Skipped {path!r}: {exc}", file=sys.stderr)
            errors += 1
    if not apply:
        print(f"Preview only. {len(pending)} eligible, {len(candidates)-len(pending)} skipped.")
        return errors

    removed = 0
    for path, top, inode, mtime in pending:
        try:
            info = path.lstat()
            if (info.st_ino, info.st_mtime_ns) != (inode, mtime):
                continue
            if not eligible(path, cutoff, device, path in trees):
                continue
            if path in trees and not clean_checkout(repo, path):
                continue
            if removed % 50 == 0 or path.is_dir():
                busy.update(active())
            if top in busy:
                continue
            if path in trees:
                git(repo, "worktree", "remove", path)
            elif path.is_dir():
                shutil.rmtree(path)
            else:
                path.unlink()
            removed += 1
            print("Removed", repr(str(path)), flush=True)
        except (OSError, subprocess.CalledProcessError) as exc:
            print(f"Cleanup failed for {path!r}: {exc}", file=sys.stderr)
            errors += 1
    change = (shutil.disk_usage(root).free - before) / 2**30
    print(f"Removed {removed}, skipped {len(candidates)-removed}. Free space change {change:+.2f} GiB")
    return errors


if __name__ == "__main__":
    parser = argparse.ArgumentParser(prog="nix run .#disk -- clean tmp", description=__doc__, allow_abbrev=False)
    parser.add_argument("--apply", action="store_true", help="delete eligible entries")
    parser.add_argument("--hours", type=int, default=24, help="minimum age in hours (default 24)")
    parser.add_argument("--worktrees", type=Path, metavar="REPO",
                        help="include clean linked worktrees of this trusted repository")
    args = parser.parse_args()
    if args.hours < 1:
        parser.error("--hours must be at least 1")
    try:
        sys.exit(int(bool(cleanup(Path("/private/tmp"), args.hours * 3600,
                                  args.apply, args.worktrees))))
    except (RuntimeError, OSError, subprocess.CalledProcessError) as exc:
        sys.exit(f"disk: {exc}")
