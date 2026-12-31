set -euo pipefail

usage() {
  cat <<'HELP'
Usage: nix run .#disk -- COMMAND

  audit [DIR ...]                     Show free space and largest subdirectories
  clean cache [uv|huggingface|kagglehub] [--apply]
                                      Preview caches, or clear one named cache
  clean tmp [--hours N] [--worktrees REPO] [--apply]
                                      Preview inactive /private/tmp entries (default 24h)
                                      Use --apply to delete eligible entries
  clean worktrees [REPO]              List registered worktrees only
  clean --all                         Preview caches and inspect tmp and worktrees
  clean --all --apply                 Clear uv, Hugging Face and KaggleHub caches only

Without arguments, show this help. Stop cache users before applying cleanup.
Sizes can include shared APFS blocks. Actual space recovered may be smaller.
HELP
}

fail() { printf 'disk: %s\n' "$*" >&2; exit 2; }

audit() {
  df -h "$HOME"
  if (( $# == 0 )); then
    set -- "$HOME/.cache" "$HOME/Engineering" "$HOME/Library" /private/tmp
  fi
  local dir
  for dir in "$@"; do
    [[ -d "$dir" ]] || { printf 'Skipping missing directory %s\n' "$dir" >&2; continue; }
    printf '\nLargest entries in %s\n' "$dir"
    if ! du -x -k -d 1 -- "$dir" | sort -rn | awk 'NR <= 16 {
      size=$1; sub(/^[0-9]+[[:space:]]+/, "")
      if (size >= 1048576) printf "%9.2f GiB  %s\n", size/1048576, $0
      else if (size >= 1024) printf "%9.2f MiB  %s\n", size/1024, $0
      else printf "%9d KiB  %s\n", size, $0
    }'; then
      printf 'Incomplete scan of %s. Some entries could not be read.\n' "$dir" >&2
    fi
  done
}

inspect_tmp() {
  if [[ /private/tmp -ef "${TMPDIR:-/tmp}" ]]; then
    audit /private/tmp
  else
    audit /private/tmp "${TMPDIR:-/tmp}"
  fi
}

cache() {
  local name="${1:-}" root="${HOME:?}/.cache" path
  local -a targets=()
  if (( $# == 0 )); then
    for name in uv huggingface kagglehub; do cache "$name"; done
    return
  fi
  (( $# == 1 )) || [[ $# == 2 && $2 == --apply ]] || fail 'Expected one cache name and optional --apply'
  case "$name" in
    uv) targets=("$root/uv") ;;
    huggingface) targets=("$root/huggingface"/{datasets,hub,modules,xet}) ;;
    kagglehub) targets=("$root/kagglehub"/{competitions,datasets,models}) ;;
    *) fail 'Choose uv, huggingface or kagglehub' ;;
  esac
  [[ "$HOME" == /* && "$HOME" != / && ! -L "$root" && ! -L "$root/$name" ]] ||
    fail "Unsafe cache root for $name"
  [[ ${preflight:-0} == 1 ]] || printf '\n%s cache (%s)\n' "$name" "${2:-preview}"
  local -a existing=()
  for path in "${targets[@]}"; do
    [[ ! -L "$path" ]] || fail "Refusing symlink $path"
    [[ -d "$path" ]] || continue
    [[ ${preflight:-0} == 1 ]] || du -sh "$path"
    existing+=("$path")
  done
  [[ ${preflight:-0} == 1 ]] && return 0
  if (( ${#existing[@]} == 0 )); then echo 'No cache directories found.'; return; fi
  [[ $# == 2 ]] || return 0
  local before after
  before=$(df -kP "$HOME" | awk 'NR==2 {print $4}')
  if [[ "$name" == uv ]]; then
    "@UV_BIN@" cache clean --cache-dir "$root/uv"
  else
    rm -rf -- "${existing[@]}"
  fi
  after=$(df -kP "$HOME" | awk 'NR==2 {print $4}')
  awk -v start="$before" -v end="$after" 'BEGIN {printf "Free space change: %+.2f GiB\n", (end-start)/1048576}'
}

apply_all() {
  local name preflight=1
  echo 'Clearing caches only. Temporary directories and worktrees will be preserved.'
  cache
  preflight=0
  for name in uv huggingface kagglehub; do
    cache "$name" --apply
  done
  df -h "$HOME"
}

case "${1:-help}" in
  help|-h|--help) usage ;;
  audit) shift; audit "$@" ;;
  clean)
    shift
    case "${1:-}" in
      cache) shift; cache "$@" ;;
      tmp) shift; exec "@PYTHON_BIN@" -I "@TMP_SCRIPT@" "$@" ;;
      worktrees) [[ $# == 1 || ( $# == 2 && $2 != -* ) ]] || fail 'Expected an optional repository path'
                 git -C "${2:-.}" worktree list ;;
      --all)
        if (( $# == 1 )); then
          echo 'Preview only. --apply clears the three caches only.'
          cache
          inspect_tmp
          git worktree list
        elif [[ $# == 2 && $2 == --apply ]]; then
          apply_all
        else
          fail 'Expected clean --all [--apply]'
        fi ;;
      *) fail 'Expected cache, tmp, worktrees or --all' ;;
    esac ;;
  *) usage >&2; exit 2 ;;
esac
