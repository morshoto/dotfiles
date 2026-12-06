#!/usr/bin/env bash

set -euo pipefail

if [[ $# -ne 3 ]]; then
  printf 'usage: %s <jq-bin> <portable-settings> <target-settings>\n' "$0" >&2
  exit 2
fi

jq_bin="$1"
portable_path="$2"
target_path="$3"
dry_run="${DRY_RUN:-0}"

[[ -x "$jq_bin" || -n "$(command -v "$jq_bin" 2>/dev/null || true)" ]] || {
  printf 'sync-agy-settings: jq binary not found: %s\n' "$jq_bin" >&2
  exit 1
}

[[ -f "$portable_path" ]] || {
  printf 'sync-agy-settings: portable settings file not found: %s\n' "$portable_path" >&2
  exit 1
}

"$jq_bin" -e 'type == "object"' "$portable_path" >/dev/null || {
  printf 'sync-agy-settings: portable settings must be a JSON object: %s\n' "$portable_path" >&2
  exit 1
}

tmp_dir="$(mktemp -d)"
cleanup() {
  rm -rf "$tmp_dir"
  if [[ -n "${tmp_target:-}" && -e "${tmp_target:-}" ]]; then
    rm -f "$tmp_target"
  fi
}
trap cleanup EXIT

existing_file="$tmp_dir/existing.json"
merged_file="$tmp_dir/merged.json"
backup_needed=0

if [[ -f "$target_path" && -s "$target_path" ]]; then
  if "$jq_bin" -e 'type == "object"' "$target_path" >/dev/null 2>&1; then
    cp "$target_path" "$existing_file"
  else
    backup_needed=1
    printf '{}\n' > "$existing_file"
  fi
else
  printf '{}\n' > "$existing_file"
fi

"$jq_bin" -S -s '.[0] * .[1]' "$existing_file" "$portable_path" > "$merged_file"

if [[ -f "$target_path" && ! -L "$target_path" && "$backup_needed" == 0 ]]; then
  current_normalized="$tmp_dir/current.json"
  if "$jq_bin" -S '.' "$target_path" > "$current_normalized" 2>/dev/null \
    && cmp -s "$current_normalized" "$merged_file"; then
    exit 0
  fi
fi

if [[ "$dry_run" == 1 ]]; then
  printf 'Would sync portable Antigravity CLI settings into %s\n' "$target_path"
  exit 0
fi

target_dir="$(dirname "$target_path")"
mkdir -p "$target_dir"

if [[ "$backup_needed" == 1 ]]; then
  backup_path="${target_path}.hm-backup"
  suffix=1
  while [[ -e "$backup_path" || -L "$backup_path" ]]; do
    backup_path="${target_path}.hm-backup.${suffix}"
    suffix=$((suffix + 1))
  done
  mv "$target_path" "$backup_path"
fi

tmp_target="$(mktemp "$target_dir/.settings.json.XXXXXX")"
cp "$merged_file" "$tmp_target"
chmod 600 "$tmp_target"
mv "$tmp_target" "$target_path"
tmp_target=""
