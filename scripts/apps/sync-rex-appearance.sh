set -euo pipefail

config_path="$PWD/config/rex/appearance.json"
sync_script="$PWD/scripts/sync-rex-appearance.sh"
[[ -f "$config_path" && -f "$sync_script" && -f "$PWD/flake.nix" ]] || {
  printf 'Run this command from the dotfiles repository root.\n' >&2
  exit 1
}

jq_bin="@JQ_BIN@"
if [[ "$jq_bin" == "@JQ_BIN@" ]]; then
  jq_bin="jq"
fi

exec bash "$sync_script" --jq-bin "$jq_bin" --config "$config_path" "$@"
