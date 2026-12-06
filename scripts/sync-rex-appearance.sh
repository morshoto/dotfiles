#!/usr/bin/env bash

set -euo pipefail

usage() {
  cat <<'EOF'
Usage: sync-rex-appearance.sh [options]

Synchronizes declarative Rex client appearance settings from config/rex/appearance.json
using official `rex do` actions.

Options:
  --config PATH          Path to appearance JSON config (default: <repo>/rex/appearance.json)
  --jq-bin PATH          Path to jq binary (default: jq)
  --rex-bin PATH         Path to rex CLI binary (default: auto-detect)
  --client CLIENT        Target Rex client label or ID (default: REX_CLIENT or local macOS app)
  --state-file PATH      Path to sync state file for duplicate-import prevention
  --optional             Skip cleanly (exit 0) if rex, server, macOS client, or Remote Control is unavailable
  --dry-run              Validate config and client actions without modifying Rex or state
  --verify-only          Verify config and installed Rex client actions without applying settings
  --force-import-theme   Import the theme file even if its hash is already recorded in state
  -h, --help             Show this help message
EOF
}

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
default_config_path="$script_dir/../config/rex/appearance.json"

config_path="$default_config_path"
jq_bin="${JQ_BIN:-jq}"
rex_bin="${REX_BIN:-}"
target_client="${REX_CLIENT:-}"
state_file="${REX_APPEARANCE_STATE_FILE:-${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/rex-appearance-state.json}"
optional=0
dry_run="${DRY_RUN:-0}"
verify_only=0
force_import_theme=0

while (( $# > 0 )); do
  case "$1" in
    --config)
      [[ $# -ge 2 ]] || { printf 'sync-rex-appearance: missing value for --config\n' >&2; exit 2; }
      config_path="$2"
      shift 2
      ;;
    --jq-bin)
      [[ $# -ge 2 ]] || { printf 'sync-rex-appearance: missing value for --jq-bin\n' >&2; exit 2; }
      jq_bin="$2"
      shift 2
      ;;
    --rex-bin)
      [[ $# -ge 2 ]] || { printf 'sync-rex-appearance: missing value for --rex-bin\n' >&2; exit 2; }
      rex_bin="$2"
      shift 2
      ;;
    --client)
      [[ $# -ge 2 ]] || { printf 'sync-rex-appearance: missing value for --client\n' >&2; exit 2; }
      target_client="$2"
      shift 2
      ;;
    --state-file)
      [[ $# -ge 2 ]] || { printf 'sync-rex-appearance: missing value for --state-file\n' >&2; exit 2; }
      state_file="$2"
      shift 2
      ;;
    --optional)
      optional=1
      shift
      ;;
    --dry-run)
      dry_run=1
      shift
      ;;
    --verify-only)
      verify_only=1
      shift
      ;;
    --force-import-theme)
      force_import_theme=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'sync-rex-appearance: unknown argument: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

skip_or_fail() {
  local message="$1"
  if [[ "$optional" == 1 ]]; then
    printf 'Skipping Rex appearance sync: %s\n' "$message"
    exit 0
  fi
  printf 'sync-rex-appearance: %s\n' "$message" >&2
  exit 1
}

resolve_jq_bin() {
  if [[ -x "$jq_bin" ]]; then
    printf '%s\n' "$jq_bin"
    return 0
  fi
  command -v "$jq_bin" 2>/dev/null || return 1
}

resolve_rex_bin() {
  if [[ -n "$rex_bin" ]]; then
    if [[ -x "$rex_bin" ]]; then
      printf '%s\n' "$rex_bin"
      return 0
    fi
    command -v "$rex_bin" 2>/dev/null || return 1
  fi

  local discovered
  discovered="$(command -v rex 2>/dev/null || true)"
  if [[ -n "$discovered" && -x "$discovered" ]]; then
    printf '%s\n' "$discovered"
    return 0
  fi

  if [[ "${REX_NO_DEFAULT_PATHS:-0}" != 1 ]]; then
    local candidate
    for candidate in \
      "$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex" \
      "/Applications/Rex.app/Contents/MacOS/rex"; do
      if [[ -x "$candidate" ]]; then
        printf '%s\n' "$candidate"
        return 0
      fi
    done
  fi

  return 1
}

sha256_file() {
  local path="$1"
  local line=""
  local hash=""
  if command -v sha256sum >/dev/null 2>&1; then
    line="$(sha256sum "$path")"
  elif command -v shasum >/dev/null 2>&1; then
    line="$(shasum -a 256 "$path")"
  else
    printf 'sync-rex-appearance: neither sha256sum nor shasum is available\n' >&2
    exit 1
  fi
  IFS=$' \t' read -r hash _ <<<"$line"
  printf '%s\n' "$hash"
}

is_remote_control_error() {
  "$jq_bin" -ne --arg s "$1" \
    '$s | test("not accepting actions|turn on remote control|remote control"; "i")' >/dev/null
}

is_theme_exists_error() {
  "$jq_bin" -ne --arg s "$1" '$s | test("already exists"; "i")' >/dev/null
}

is_theme_missing_error() {
  "$jq_bin" -ne --arg s "$1" \
    '$s | test("not found|no theme|unknown theme|no matching theme|does not exist"; "i")' >/dev/null
}

jq_bin="$(resolve_jq_bin)" || {
  printf 'sync-rex-appearance: jq binary not found: %s\n' "$jq_bin" >&2
  exit 1
}

[[ -f "$config_path" ]] || {
  printf 'sync-rex-appearance: appearance config not found: %s\n' "$config_path" >&2
  exit 1
}

config_errors="$("$jq_bin" -r '
  def check_no_host_path($s):
    ($s | test("(/Users/|/home/|/nix/store/)") or startswith("~/")) | not;

  [
    (if type != "object" then "config root must be a JSON object" else empty end),
    (if ((.settings | type) != "array") or ((.settings | length) == 0) then
      "config.settings must be a non-empty array"
    else empty end),
    (if (.theme // null) != null then
      if (.theme | type) != "object" then
        "config.theme must be an object"
      else
        (if ((.theme.name | type) != "string") or ((.theme.name | length) == 0) then
          "config.theme.name must be a non-empty string"
        else empty end),
        (if ((.theme.file | type) != "string") or ((.theme.file | length) == 0) then
          "config.theme.file must be a non-empty string"
        elif (.theme.file | startswith("/") or startswith("~/") or test("(^|/)\\.\\.(/|$)")) then
          "config.theme.file must be a clean relative path"
        else empty end),
        (if ((.theme.paletteAction | type) != "string") or ((.theme.paletteAction | startswith("client.setting.themes.")) | not) then
          "config.theme.paletteAction must start with client.setting.themes."
        else empty end)
      end
    else empty end),
    (if (.settings | type) == "array" then
      (.settings | to_entries[] |
        if (.value | type) != "object" then
          "config.settings[\(.key)] must be an object"
        else
          (if ((.value.action | type) != "string") or ((.value.action | startswith("client.setting.")) | not) then
            "config.settings[\(.key)].action must start with client.setting."
          else empty end),
          (if ((.value | has("value")) | not) or (((.value.value | type) == "string" or (.value.value | type) == "number" or (.value.value | type) == "boolean") | not) then
            "config.settings[\(.key)].value must be a string, number, or boolean"
          else empty end),
          (if (.value.value | type) == "string" and (check_no_host_path(.value.value) | not) then
            "config.settings[\(.key)].value must not contain machine-specific paths"
          else empty end)
        end
      ),
      (
        ([.settings[].action] + (if (.theme.paletteAction? // null) != null then [.theme.paletteAction] else [] end))
        | group_by(.)
        | map(select(length > 1) | .[0])
        | .[]
        | "duplicate action configured: \(.)"
      )
    else empty end)
  ] | .[]
' "$config_path")" || {
  printf 'sync-rex-appearance: failed to parse config JSON: %s\n' "$config_path" >&2
  exit 1
}

if [[ -n "$config_errors" ]]; then
  printf 'sync-rex-appearance: invalid appearance config %s:\n%s\n' "$config_path" "$config_errors" >&2
  exit 1
fi

config_dir="$(cd "$(dirname "$config_path")" && pwd)"
config_sha256="$(sha256_file "$config_path")"

has_theme="$("$jq_bin" -r 'if (.theme // null) != null then "1" else "0" end' "$config_path")"
theme_name=""
theme_rel_path=""
theme_abs_path=""
theme_palette_action=""
theme_sha256=""

if [[ "$has_theme" == 1 ]]; then
  theme_name="$("$jq_bin" -r '.theme.name' "$config_path")"
  theme_rel_path="$("$jq_bin" -r '.theme.file' "$config_path")"
  theme_palette_action="$("$jq_bin" -r '.theme.paletteAction' "$config_path")"
  theme_abs_path="$config_dir/$theme_rel_path"
  [[ -f "$theme_abs_path" && -s "$theme_abs_path" ]] || {
    printf 'sync-rex-appearance: theme file not found or empty: %s\n' "$theme_abs_path" >&2
    exit 1
  }
  theme_dir="$(cd "$(dirname "$theme_abs_path")" && pwd)"
  theme_abs_path="$theme_dir/$(basename "$theme_abs_path")"
  theme_sha256="$(sha256_file "$theme_abs_path")"
fi

if ! resolved_rex_bin="$(resolve_rex_bin)"; then
  skip_or_fail 'rex CLI not found (install Rex or add `rex` to PATH)'
fi
rex_bin="$resolved_rex_bin"

tmp_dir="$(mktemp -d)"
tmp_state=""
cleanup() {
  rm -rf "$tmp_dir"
  if [[ -n "$tmp_state" && -e "$tmp_state" ]]; then
    rm -f "$tmp_state"
  fi
}
trap cleanup EXIT

clients_json="$tmp_dir/clients.json"
clients_err="$tmp_dir/clients.err"
if ! "$rex_bin" --autostart=false client ls --json >"$clients_json" 2>"$clients_err"; then
  err_text="$(cat "$clients_err")"
  skip_or_fail "Rex server is not reachable (${err_text:-connection failed}); start Rex.app and run 'nix run \"path:\$PWD#sync-rex-appearance\"'"
fi

selected_clients_json="$tmp_dir/selected-clients.json"
"$jq_bin" --arg target "$target_client" '
  [
    .clients[]?
    | select(.connection_state == "connected" and .info.kind == "app")
  ] as $apps
  | if $target != "" then
      [$apps[] | select(.client_id == $target or (.info.label // "") == $target)]
    else
      ([$apps[] | select(.info.platform == "macos")] as $mac_apps
      | if ($mac_apps | length) > 1 then
          ([$mac_apps[] | select((.principal.transport // "") == "unix")] as $local_apps
          | if ($local_apps | length) == 1 then $local_apps else $mac_apps end)
        else
          $mac_apps
        end)
    end
' "$clients_json" >"$selected_clients_json" || {
  printf 'sync-rex-appearance: failed to parse `rex client ls --json` output\n' >&2
  exit 1
}

client_count="$("$jq_bin" 'length' "$selected_clients_json")"
if [[ "$client_count" == 0 ]]; then
  if [[ -n "$target_client" ]]; then
    skip_or_fail "no connected Rex client matching '$target_client'"
  fi
  skip_or_fail "no connected Rex macOS client; open Rex.app and run 'nix run \"path:\$PWD#sync-rex-appearance\"'"
fi

if (( client_count > 1 )); then
  available_clients="$("$jq_bin" -r '.[] | "  - \(.info.label // "(unlabeled)") (\(.client_id))"' "$selected_clients_json")"
  printf 'sync-rex-appearance: multiple connected Rex macOS clients found; select one with --client:\n%s\n' \
    "$available_clients" >&2
  exit 1
fi

client_id="$("$jq_bin" -r '.[0].client_id' "$selected_clients_json")"
client_label="$("$jq_bin" -r '.[0].info.label // ""' "$selected_clients_json")"
client_version="$("$jq_bin" -r '.[0].info.version // "unknown"' "$selected_clients_json")"
client_display="${client_label:-$client_id}"
client_state_key="${client_label:-$client_id}"

actions_json="$tmp_dir/actions.json"
actions_err="$tmp_dir/actions.err"
if ! "$rex_bin" --autostart=false -C "$client_id" actions --json >"$actions_json" 2>"$actions_err"; then
  err_text="$(cat "$actions_err")"
  printf 'sync-rex-appearance: failed to query supported actions for %s: %s\n' \
    "$client_display" "${err_text:-unknown error}" >&2
  exit 1
fi

action_validation_errors="$("$jq_bin" -r --slurpfile catalog "$actions_json" '
  . as $cfg
  | ($catalog[0].actions // [] | map({(.name): .}) | add // {}) as $actions

  | def type_matches($expected; $actual; $val):
      if $expected == null then true
      elif $expected == "integer" then ($actual == "number" and (($val | floor) == $val))
      else ($expected == $actual)
      end;

  [
    (if ($cfg.theme // null) != null then
      $cfg.theme.paletteAction as $palette_action
      | (if ($actions | has("client.theme.import") | not) then
          "unsupported action: client.theme.import"
        elif (($actions["client.theme.import"].args.properties.path.type // null) != "string") then
          "incompatible schema for client.theme.import: expected string path argument"
        else empty end),
        (if ($actions | has($palette_action) | not) then
          "unsupported action: \($palette_action)"
        elif (($actions[$palette_action].args.properties.value.type // null) != "string") then
          "incompatible schema for \($palette_action): expected string value argument"
        else empty end)
    else empty end),
    ($cfg.settings[] |
      .action as $name
      | .value as $val
      | ($val | type) as $val_type
      | if ($actions | has($name) | not) then
          "unsupported action: \($name)"
        else
          ($actions[$name].args.properties.value // null) as $prop
          | if $prop == null then
              "incompatible schema for \($name): missing value argument"
            elif (type_matches($prop.type // null; $val_type; $val) | not) then
              "incompatible value type for \($name): expected \($prop.type), got \($val_type)"
            elif (($prop.enum // null) != null) and (($prop.enum | index($val)) == null) then
              "unsupported enum value for \($name): \($val | tojson) not in \($prop.enum | join(", "))"
            else empty end
        end
    )
  ] | .[]
' "$config_path")" || {
  printf 'sync-rex-appearance: failed to validate client action catalog\n' >&2
  exit 1
}

if [[ -n "$action_validation_errors" ]]; then
  printf 'sync-rex-appearance: Rex client %s (version %s) does not support all configured appearance actions:\n%s\n' \
    "$client_display" "$client_version" "$action_validation_errors" >&2
  exit 1
fi

settings_count="$("$jq_bin" '.settings | length' "$config_path")"
verified_action_count="$settings_count"
if [[ "$has_theme" == 1 ]]; then
  verified_action_count=$((verified_action_count + 2))
fi

if [[ "$verify_only" == 1 ]]; then
  printf 'Verified %s Rex appearance actions on %s (Rex %s).\n' \
    "$verified_action_count" "$client_display" "$client_version"
  exit 0
fi

existing_state_file="$tmp_dir/state-existing.json"
if [[ -f "$state_file" && -s "$state_file" ]] \
  && "$jq_bin" -e 'type == "object"' "$state_file" >/dev/null 2>&1; then
  cp "$state_file" "$existing_state_file"
else
  printf '{}\n' >"$existing_state_file"
fi

previous_theme_sha256=""
needs_theme_import=0
if [[ "$has_theme" == 1 ]]; then
  previous_theme_sha256="$("$jq_bin" -r \
    --arg client "$client_state_key" \
    --arg theme "$theme_name" \
    '.clients[$client].themes[$theme].sha256 // ""' \
    "$existing_state_file")"
  if [[ "$force_import_theme" == 1 || "$previous_theme_sha256" != "$theme_sha256" ]]; then
    needs_theme_import=1
  fi
fi

if [[ "$dry_run" == 1 ]]; then
  printf 'Would sync Rex appearance for %s (Rex %s):\n' "$client_display" "$client_version"
  if [[ "$has_theme" == 1 ]]; then
    if [[ "$needs_theme_import" == 1 ]]; then
      printf '  - import theme %s from %s\n' "$theme_name" "$theme_abs_path"
    else
      printf '  - reuse already imported theme %s\n' "$theme_name"
    fi
    printf '  - %s = %s\n' "$theme_palette_action" "$("$jq_bin" -cn --arg v "$theme_name" '$v')"
  fi
  "$jq_bin" -r '.settings[] | "  - \(.action) = \(.value | tojson)"' "$config_path"
  exit 0
fi

last_action_err=""
run_rex_action() {
  local action="$1"
  local args_json="$2"
  local out_file="$tmp_dir/action.out"
  local err_file="$tmp_dir/action.err"

  if "$rex_bin" --autostart=false -C "$client_id" do "$action" --args "$args_json" --json \
    >"$out_file" 2>"$err_file"; then
    last_action_err=""
    return 0
  fi

  last_action_err="$(cat "$err_file")"
  if is_remote_control_error "$last_action_err"; then
    skip_or_fail "Remote Control is disabled in Rex.app; enable Settings > General > Client Info > Remote Control, then run 'nix run \"path:\$PWD#sync-rex-appearance\"'"
  fi
  return 1
}

recorded_theme_sha256="$previous_theme_sha256"
theme_status="none"

if [[ "$has_theme" == 1 ]]; then
  import_args="$("$jq_bin" -cn --arg path "$theme_abs_path" '{path: $path}')"
  palette_args="$("$jq_bin" -cn --arg value "$theme_name" '{value: $value}')"

  if [[ "$needs_theme_import" == 1 ]]; then
    if run_rex_action "client.theme.import" "$import_args"; then
      recorded_theme_sha256="$theme_sha256"
      theme_status="imported"
    elif is_theme_exists_error "$last_action_err"; then
      if [[ -n "$previous_theme_sha256" && "$previous_theme_sha256" != "$theme_sha256" ]]; then
        printf 'Warning: Rex already has a custom theme named %s; remove it in Rex Settings > Themes and re-run with --force-import-theme to import updated colors.\n' \
          "$theme_name" >&2
        theme_status="existing-outdated"
      else
        recorded_theme_sha256="$theme_sha256"
        theme_status="already-imported"
      fi
    else
      printf 'sync-rex-appearance: failed to import theme %s (%s): %s\n' \
        "$theme_name" "$theme_abs_path" "${last_action_err:-unknown error}" >&2
      exit 1
    fi

    if ! run_rex_action "$theme_palette_action" "$palette_args"; then
      printf 'sync-rex-appearance: failed to select theme via %s: %s\n' \
        "$theme_palette_action" "${last_action_err:-unknown error}" >&2
      exit 1
    fi
  else
    if run_rex_action "$theme_palette_action" "$palette_args"; then
      theme_status="reused"
    elif is_theme_missing_error "$last_action_err"; then
      if ! run_rex_action "client.theme.import" "$import_args"; then
        printf 'sync-rex-appearance: failed to re-import missing theme %s: %s\n' \
          "$theme_name" "${last_action_err:-unknown error}" >&2
        exit 1
      fi
      recorded_theme_sha256="$theme_sha256"
      if ! run_rex_action "$theme_palette_action" "$palette_args"; then
        printf 'sync-rex-appearance: failed to select re-imported theme via %s: %s\n' \
          "$theme_palette_action" "${last_action_err:-unknown error}" >&2
        exit 1
      fi
      theme_status="re-imported"
    else
      printf 'sync-rex-appearance: failed to select theme via %s: %s\n' \
        "$theme_palette_action" "${last_action_err:-unknown error}" >&2
      exit 1
    fi
  fi
fi

applied_settings=0
while IFS= read -r setting_entry; do
  [[ -n "$setting_entry" ]] || continue
  action="$("$jq_bin" -r '.action' <<<"$setting_entry")"
  args_json="$("$jq_bin" -c '{value: .value}' <<<"$setting_entry")"
  if ! run_rex_action "$action" "$args_json"; then
    printf 'sync-rex-appearance: failed to apply %s (%s): %s\n' \
      "$action" "$args_json" "${last_action_err:-unknown error}" >&2
    exit 1
  fi
  applied_settings=$((applied_settings + 1))
done < <("$jq_bin" -c '.settings[]' "$config_path")

synced_at="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
updated_state_file="$tmp_dir/state-updated.json"
"$jq_bin" -S \
  --arg client "$client_state_key" \
  --arg client_version "$client_version" \
  --arg config_sha256 "$config_sha256" \
  --arg synced_at "$synced_at" \
  --arg has_theme "$has_theme" \
  --arg theme_name "$theme_name" \
  --arg theme_sha256 "$recorded_theme_sha256" \
  --arg theme_path "$theme_abs_path" \
  '
  .version = 1
  | .clients = (.clients // {})
  | .clients[$client] = ((.clients[$client] // {})
      | .clientVersion = $client_version
      | .configSha256 = $config_sha256
      | .lastSyncedAt = $synced_at
      | .themes = (.themes // {})
      | if $has_theme == "1" and $theme_sha256 != "" then
          .themes[$theme_name] = {
            sha256: $theme_sha256,
            path: $theme_path
          }
        else . end
    )
  ' "$existing_state_file" >"$updated_state_file"

state_dir="$(dirname "$state_file")"
mkdir -p "$state_dir"
tmp_state="$(mktemp "$state_dir/.rex-appearance-state.json.XXXXXX")"
cp "$updated_state_file" "$tmp_state"
chmod 600 "$tmp_state"
mv "$tmp_state" "$state_file"
tmp_state=""

if [[ "$has_theme" == 1 ]]; then
  printf 'Synced Rex appearance for %s (theme: %s [%s], %s settings applied).\n' \
    "$client_display" "$theme_name" "$theme_status" "$applied_settings"
else
  printf 'Synced Rex appearance for %s (%s settings applied).\n' \
    "$client_display" "$applied_settings"
fi
