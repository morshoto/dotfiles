# Nix Flake Commands

Run these commands from the repository root. The examples use `path:$PWD` so
Nix evaluates the current working tree, including local edits, rather than only
the Git snapshot. The shorter `nix run .#switch` form is also available from
the repository root.

## Inspect and validate

| Command | Purpose |
| --- | --- |
| `nix run "path:$PWD#help"` | List the available `nix run` commands and their purposes. |
| `nix flake show "path:$PWD"` | List the outputs exposed by this flake. |
| `nix flake check --all-systems "path:$PWD"` | Evaluate and run the flake checks for all supported systems. |
| `nix run "path:$PWD#check"` | Run the flake checks for the current system. |
| `nix run "path:$PWD#check" -- --all-systems` | Run the flake checks for all supported systems through the app. |
| `nix run "path:$PWD#build"` | Build the Home Manager generation without activating it. |

## Disk usage and cleanup

```sh
nix run "path:$PWD#disk" -- help
nix run "path:$PWD#disk" -- audit
nix run "path:$PWD#disk" -- audit "$HOME/Engineering" /private/tmp
nix run "path:$PWD#disk" -- clean --all
nix run "path:$PWD#disk" -- clean worktrees "$HOME/Engineering/dotfiles"
nix run "path:$PWD#disk" -- clean cache huggingface
```

The default audit scans ~/.cache, ~/Engineering, ~/Library and /private/tmp.
Large scans can take several minutes. Shared blocks may inflate size estimates.
The combined preview lists worktrees in the current repository. Use a separate command to
review and remove inactive entries in /private/tmp.

```sh
nix run .#disk -- clean tmp
nix run .#disk -- clean tmp --apply
# Include linked worktrees from a trusted repository, with a one-hour cutoff
nix run .#disk -- clean tmp --hours 1 --worktrees "$HOME/Engineering/framekit"
nix run .#disk -- clean tmp --hours 1 --worktrees "$HOME/Engineering/framekit" --apply
```

The default cutoff is 24 hours. Each invocation scans again. Stop relevant jobs
before applying because process checks are snapshots. The cleaner skips visible
active paths, foreign-owned entries, recent files, read-only files, sockets and
Git checkouts. It never follows symlinks. With `--worktrees REPO`, clean,
unlocked linked worktrees under /private/tmp with a commit reachable from a
branch, remote or tag can also be removed through Git. Git may discard ignored
build products. The main checkout and branches are preserved. Review the preview
before applying. Deletion bypasses Trash.

Stop jobs using these caches before cleanup. Run `nix run .#disk -- clean --all --apply`
to clear all three supported caches. This skips the temporary directory and
worktree scans and preserves both categories.

For one cache, add `--apply` to a named cache
preview. For example, `nix run .#disk -- clean cache uv --apply` runs uv's
cache cleaner on ~/.cache/uv. The other choices remove only the following
subdirectories under ~/.cache, preserving credential files at the cache root.

- `huggingface` removes datasets, hub, modules and xet.
- `kagglehub` removes competitions, datasets and models.

## Apply configuration

| Command | Purpose |
| --- | --- |
| `nix run "path:$PWD#switch"` | Apply the Home Manager configuration for the current user with English live progress and the unread-news count when available. Existing files and conflicting skill-directory symlinks are preserved with an `hm-backup` suffix; full activation details are shown if the switch fails. |
| `nix run "path:$PWD#darwin-switch"` | Apply nix-darwin system settings and Home Manager; this command uses `sudo`. |
| `./scripts/bootstrap` | Set up a fresh supported Apple Silicon Mac and apply its Home Manager configuration. |
| `nix run "path:$PWD#install-vscode-extensions"` | Install missing IDs from the curated `config/vscode/extensions.txt` manifest with VS Code's `code` command. Existing extra extensions are left alone. |
| `nix run "path:$PWD#sync-rex-appearance"` | Verify supported actions on a connected macOS Rex client and apply `config/rex/appearance.json` and `config/rex/themes/TokyoNight-Ghostty` via official `rex do` actions (requires Remote Control enabled in Rex.app). Pass `-- --dry-run` or `-- --verify-only` to inspect without changing settings. |

## Maintain the flake

| Command | Purpose |
| --- | --- |
| `nix run "path:$PWD#fmt"` | Format Nix files below the current directory. Add `-- --check` to check formatting without writing changes. |
| `nix flake update --flake "path:$PWD"` | Update the locked flake inputs without applying the configuration. |
| `nix run "path:$PWD#update"` | Update flake inputs, list changed inputs with their old and new revisions, then apply the Home Manager configuration. This modifies `flake.lock` and may change installed packages. |
| `nix run "path:$PWD#export-vscode-extensions"` | List installed extension IDs absent from `config/vscode/extensions.txt`, without changing files. Use `-- --add publisher.extension` to add an installed ID, then review `git diff -- config/vscode/extensions.txt`. Repeat `--add` for multiple IDs. |
| `nix develop "path:$PWD"` | Enter the repository's development shell. |
| `nix profile add "path:$PWD#dotfiles-pkg"` | Install the compatibility package into a Nix profile. Home Manager is the primary package manager for this repository. |

## Warnings

The tracked host keeps `dotfilesDir` as a path value so Home Manager's
out-of-store symlink derivations retain the required store context. The
remaining `builtins.derivation` warning for `options.json` comes from the
Nixpkgs option-docs builder (`nixpkgs` input,
`nixos/lib/make-options-doc/default.nix`), evaluated as part of Home Manager's
option docs. Its generated derivation refers to the Nixpkgs source without
preserving the required store context. Fixing that requires an upstream
Nixpkgs change or a local fork/override; this repo does not suppress the
warning. A warning alone does not mean the check failed: confirm that the
command exits successfully and the checks report success.
