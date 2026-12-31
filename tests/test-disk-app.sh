#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
sandbox="$(mktemp -d)"
trap 'rm -rf "$sandbox"' EXIT
export HOME="$sandbox/home"
cache="$HOME/.cache"
mkdir -p "$cache/huggingface/hub" "$cache/kagglehub/models" "$sandbox/keep"
touch "$cache/huggingface/token" "$cache/huggingface/stored_tokens" "$cache/huggingface/hub/model"
disk() { bash "$repo_root/scripts/apps/disk.sh" "$@"; }

disk audit "$cache" > "$sandbox/report"
grep -Fq "$cache/huggingface" "$sandbox/report"
disk clean cache > "$sandbox/preview"
grep -Fq "$cache/huggingface/hub" "$sandbox/preview"
[[ -f "$cache/huggingface/hub/model" ]]
for invalid in worktrees unknown; do
  if disk clean "$invalid" --apply; then exit 1; fi
done
disk clean cache huggingface --apply
[[ ! -e "$cache/huggingface/hub" && -f "$cache/huggingface/token" ]]
[[ -f "$cache/huggingface/stored_tokens" && -d "$cache/kagglehub/models" ]]
mkdir "$cache/huggingface/hub"
if disk clean --all --apply extra; then exit 1; fi
[[ -d "$cache/kagglehub/models" ]]
disk clean --all --apply
[[ ! -e "$cache/kagglehub/models" && ! -e "$cache/huggingface/hub" ]]
[[ -f "$cache/huggingface/token" && -f "$cache/huggingface/stored_tokens" ]]
mkdir "$sandbox/keep/hub"
mv "$cache/huggingface" "$cache/original"
ln -s "$sandbox/keep" "$cache/huggingface"
if disk clean cache huggingface --apply; then exit 1; fi
[[ -d "$sandbox/keep/hub" ]]
printf 'ok: disk app\n'
