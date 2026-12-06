#!/usr/bin/env bash

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

file_mode() {
  if stat -f '%Lp' "$1" >/dev/null 2>&1; then
    stat -f '%Lp' "$1"
  else
    stat -c '%a' "$1"
  fi
}

rex_init="$repo_root/config/rex/init.lua"
appearance_config="$repo_root/config/rex/appearance.json"
theme_file="$repo_root/config/rex/themes/TokyoNight-Ghostty"
rex_readme="$repo_root/config/rex/README.md"
rex_skill="$repo_root/ai/skills/rex/SKILL.md"
sync_script="$repo_root/scripts/sync-rex-appearance.sh"
app_script="$repo_root/scripts/apps/sync-rex-appearance.sh"

[[ -f "$rex_init" ]] || fail "config/rex/init.lua exists"
[[ -f "$appearance_config" ]] || fail "config/rex/appearance.json exists"
[[ -f "$theme_file" ]] || fail "TokyoNight-Ghostty theme file exists"
[[ -f "$rex_readme" ]] || fail "config/rex/README.md exists"
[[ -f "$rex_skill" ]] || fail "ai/skills/rex/SKILL.md exists"
[[ -x "$sync_script" ]] || fail "scripts/sync-rex-appearance.sh is executable"
[[ -f "$app_script" ]] || fail "scripts/apps/sync-rex-appearance.sh exists"

# Preserve PR #44 init.lua keybinding and ensure no invented Lua appearance keys.
grep -Fq 'rex.bind("alt+[IntlYen]", "pane.send_key", { key = "\\" })' "$rex_init" \
  || fail "config/rex/init.lua preserves the existing JIS Option+Yen keybinding"
if grep -Eq 'rex\.set[[:space:]]*\(' "$rex_init"; then
  fail "config/rex/init.lua does not invent unsupported Lua appearance settings"
fi

# Ensure sync script uses official rex actions rather than undocumented macOS preference keys.
if grep -Eq 'defaults[[:space:]]+(read|write)|plutil|com\.superlogical\.rex\.plist' "$sync_script"; then
  fail "sync-rex-appearance.sh does not read or write undocumented macOS preference keys"
fi

if git -C "$repo_root" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  for tracked in config/rex/init.lua config/rex/appearance.json config/rex/themes/TokyoNight-Ghostty config/rex/README.md; do
    if git -C "$repo_root" check-ignore -q "$tracked"; then
      fail "$tracked must not be git-ignored"
    fi
  done
fi

# Verify Home Manager and package integration.
grep -Fq '".config/rex/init.lua"' "$repo_root/nix/home/rex.nix" \
  || fail "Home Manager preserves ~/.config/rex/init.lua link"
grep -Fq '".config/rex/appearance.json"' "$repo_root/nix/home/rex.nix" \
  || fail "Home Manager links ~/.config/rex/appearance.json"
grep -Fq '".config/rex/themes/TokyoNight-Ghostty"' "$repo_root/nix/home/rex.nix" \
  || fail "Home Manager links ~/.config/rex/themes/TokyoNight-Ghostty"
grep -Fq 'sync-rex-appearance.sh' "$repo_root/nix/home/rex.nix" \
  || fail "Home Manager activation invokes sync-rex-appearance.sh"
grep -Fq -- '--optional' "$repo_root/nix/home/rex.nix" \
  || fail "Home Manager activation runs Rex appearance sync in optional mode"
grep -Fq 'jetbrains-mono' "$repo_root/nix/packages.nix" \
  || fail "packages.nix installs JetBrains Mono to match Ghostty's default font"
grep -Fq 'sync-rex-appearance' "$repo_root/nix/apps.nix" \
  || fail "flake apps expose sync-rex-appearance"

# Verify Tokyo Night theme colors match Ghostty's TokyoNight theme + ghostty/config cursor-color.
for expected_line in \
  'palette = 0=#15161e' \
  'palette = 15=#c0caf5' \
  'background = #1a1b26' \
  'foreground = #c0caf5' \
  'cursor-color = #ff88ff' \
  'cursor-text = #15161e' \
  'selection-background = #33467c' \
  'selection-foreground = #c0caf5'; do
  grep -Fqx "$expected_line" "$theme_file" \
    || fail "TokyoNight-Ghostty theme includes: $expected_line"
done

jq_bin="$(command -v jq)"
[[ -n "$jq_bin" ]] || fail "jq is available for Rex tests"

# Verify config/rex/appearance.json matches Ghostty config and requested Rex appearance settings.
"$jq_bin" -e '
  .theme.name == "TokyoNight-Ghostty"
  and .theme.file == "themes/TokyoNight-Ghostty"
  and .theme.paletteAction == "client.setting.themes.dark.palette"
  and ([.settings[] | {(.action): .value}] | add) == {
    "client.setting.interface.appearance.scheme": "dark",
    "client.setting.interface.appearance.style": "classic",
    "client.setting.interface.appearance.tint": true,
    "client.setting.interface.panes.density": "compact",
    "client.setting.interface.panes.headers": "hidden",
    "client.setting.interface.active_panes.active_border": false,
    "client.setting.interface.pane_padding.horizontal": 20,
    "client.setting.interface.pane_padding.vertical": 5,
    "client.setting.terminal.typography.font": "JetBrains Mono",
    "client.setting.terminal.typography.size": 13,
    "client.setting.terminal.cursor.style": "block",
    "client.setting.terminal.cursor.blink": "normal"
  }
' "$appearance_config" >/dev/null \
  || fail "config/rex/appearance.json declares the expected Ghostty-matched Rex settings"

# Create isolated test harness with a mock rex CLI.
test_root="$(mktemp -d)"
trap 'rm -rf "$test_root"' EXIT
mock_bin="$test_root/bin"
mkdir -p "$mock_bin"
log_file="$test_root/rex-do.log"
state_file="$test_root/state/rex-appearance-state.json"

cat >"$test_root/actions-valid.json" <<'JSON'
{
  "actions": [
    {
      "name": "client.theme.import",
      "args": { "type": "object", "required": ["path"], "properties": { "path": { "type": "string" } } }
    },
    {
      "name": "client.setting.themes.dark.palette",
      "args": { "type": "object", "required": ["value"], "properties": { "value": { "type": "string" } } }
    },
    {
      "name": "client.setting.interface.appearance.scheme",
      "args": { "type": "object", "properties": { "value": { "type": "string", "enum": ["auto", "light", "dark"] } } }
    },
    {
      "name": "client.setting.interface.appearance.style",
      "args": { "type": "object", "properties": { "value": { "type": "string", "enum": ["glass", "classic"] } } }
    },
    {
      "name": "client.setting.interface.appearance.tint",
      "args": { "type": "object", "properties": { "value": { "type": "boolean" } } }
    },
    {
      "name": "client.setting.interface.panes.density",
      "args": { "type": "object", "properties": { "value": { "type": "string", "enum": ["comfortable", "compact"] } } }
    },
    {
      "name": "client.setting.interface.panes.headers",
      "args": { "type": "object", "properties": { "value": { "type": "string", "enum": ["always_show", "on_hover", "hidden"] } } }
    },
    {
      "name": "client.setting.interface.active_panes.active_border",
      "args": { "type": "object", "properties": { "value": { "type": "boolean" } } }
    },
    {
      "name": "client.setting.interface.pane_padding.horizontal",
      "args": { "type": "object", "properties": { "value": { "type": "number" } } }
    },
    {
      "name": "client.setting.interface.pane_padding.vertical",
      "args": { "type": "object", "properties": { "value": { "type": "number" } } }
    },
    {
      "name": "client.setting.terminal.typography.font",
      "args": { "type": "object", "required": ["value"], "properties": { "value": { "type": "string" } } }
    },
    {
      "name": "client.setting.terminal.typography.size",
      "args": { "type": "object", "properties": { "value": { "type": "number" } } }
    },
    {
      "name": "client.setting.terminal.cursor.style",
      "args": { "type": "object", "properties": { "value": { "type": "string", "enum": ["block", "bar", "underline"] } } }
    },
    {
      "name": "client.setting.terminal.cursor.blink",
      "args": { "type": "object", "properties": { "value": { "type": "string", "enum": ["off", "slow", "normal", "fast", "custom"] } } }
    }
  ]
}
JSON

"$jq_bin" 'del(.actions[] | select(.name == "client.setting.interface.active_panes.active_border"))' \
  "$test_root/actions-valid.json" >"$test_root/actions-missing.json"

"$jq_bin" '(.actions[] | select(.name == "client.setting.interface.appearance.style").args.properties.value.enum) = ["glass"]' \
  "$test_root/actions-valid.json" >"$test_root/actions-bad-enum.json"

cat >"$mock_bin/rex" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail

client=""
while (( $# > 0 )); do
  case "$1" in
    --autostart=*)
      shift
      ;;
    -C|--client)
      client="$2"
      shift 2
      ;;
    *)
      break
      ;;
  esac
done

cmd="${1:-}"
shift || true

case "$cmd" in
  client)
    sub="${1:-}"
    [[ "$sub" == "ls" ]] || exit 2
    if [[ "${MOCK_SERVER_DOWN:-0}" == 1 ]]; then
      printf 'Error: could not connect to Rex server\n' >&2
      exit 1
    fi
    if [[ "${MOCK_NO_MAC_CLIENT:-0}" == 1 ]]; then
      printf '{"clients":[]}\n'
      exit 0
    fi
    client_id="${MOCK_CLIENT_ID:-client:test-1}"
    cat <<JSON
{
  "clients": [
    {
      "client_id": "$client_id",
      "info": {
        "kind": "app",
        "platform": "macos",
        "name": "Rex",
        "version": "1.0.0",
        "label": "Test Mac"
      },
      "principal": { "kind": "peer", "transport": "unix" },
      "connection_state": "connected"
    }
  ]
}
JSON
    ;;
  actions)
    cat "${MOCK_ACTIONS_FILE:?}"
    ;;
  do)
    action="$1"
    shift
    args_json=""
    while (( $# > 0 )); do
      case "$1" in
        --args)
          args_json="$2"
          shift 2
          ;;
        --json)
          shift
          ;;
        *)
          shift
          ;;
      esac
    done
    printf '%s\t%s\t%s\n' "$client" "$action" "$args_json" >> "${MOCK_LOG_FILE:?}"
    if [[ "${MOCK_REMOTE_CONTROL_OFF:-0}" == 1 ]]; then
      printf 'Error: Rex.app is not accepting actions. Turn on Remote Control in its Settings under General.\n' >&2
      exit 1
    fi
    if [[ "$action" == "client.theme.import" && "${MOCK_THEME_EXISTS:-0}" == 1 ]]; then
      printf 'Error: A theme with this name already exists.\n' >&2
      exit 1
    fi
    if [[ "$action" == "client.theme.import" && -n "${MOCK_IMPORTED_MARKER:-}" ]]; then
      touch "$MOCK_IMPORTED_MARKER"
    fi
    if [[ "$action" == "client.setting.themes.dark.palette" && "${MOCK_THEME_DELETED:-0}" == 1 ]]; then
      if [[ ! -f "${MOCK_IMPORTED_MARKER:?}" ]]; then
        printf 'Error: Theme not found\n' >&2
        exit 1
      fi
    fi
    printf '{"ok":true}\n'
    ;;
  *)
    printf 'unexpected mock rex command: %s\n' "$cmd" >&2
    exit 2
    ;;
esac
MOCK
chmod +x "$mock_bin/rex"

# 1. Missing rex CLI: optional mode skips cleanly, strict mode fails.
out="$(PATH=/usr/bin:/bin REX_NO_DEFAULT_PATHS=1 "$sync_script" --optional --jq-bin "$jq_bin" --config "$appearance_config" --state-file "$state_file")"
grep -Fq 'Skipping Rex appearance sync: rex CLI not found' <<<"$out" \
  || fail "optional mode skips cleanly when rex CLI is missing"
if PATH=/usr/bin:/bin REX_NO_DEFAULT_PATHS=1 "$sync_script" --jq-bin "$jq_bin" --config "$appearance_config" --state-file "$state_file" >/dev/null 2>&1; then
  fail "strict mode fails when rex CLI is missing"
fi

# 2. Server unreachable / no macOS client: optional skips cleanly, strict fails.
out="$(MOCK_SERVER_DOWN=1 "$sync_script" --optional --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$state_file")"
grep -Fq 'Skipping Rex appearance sync: Rex server is not reachable' <<<"$out" \
  || fail "optional mode skips cleanly when Rex server is not running"

out="$(MOCK_NO_MAC_CLIENT=1 "$sync_script" --optional --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$state_file")"
grep -Fq 'Skipping Rex appearance sync: no connected Rex macOS client' <<<"$out" \
  || fail "optional mode skips cleanly when no macOS Rex client is connected"

if MOCK_NO_MAC_CLIENT=1 "$sync_script" --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$state_file" >/dev/null 2>&1; then
  fail "strict mode fails when no macOS Rex client is connected"
fi

# 3. Unsupported actions or enum values fail BEFORE applying any settings.
: >"$log_file"
if MOCK_ACTIONS_FILE="$test_root/actions-missing.json" MOCK_LOG_FILE="$log_file" \
  "$sync_script" --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$state_file" >/dev/null 2>&1; then
  fail "missing required action fails validation"
fi
[[ ! -s "$log_file" ]] || fail "missing action aborts before invoking any rex do actions"

if MOCK_ACTIONS_FILE="$test_root/actions-bad-enum.json" MOCK_LOG_FILE="$log_file" \
  "$sync_script" --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$state_file" >/dev/null 2>&1; then
  fail "unsupported enum value fails validation"
fi
[[ ! -s "$log_file" ]] || fail "unsupported enum value aborts before invoking any rex do actions"

# 4. --verify-only and --dry-run validate without mutating Rex or writing state.
out="$(MOCK_ACTIONS_FILE="$test_root/actions-valid.json" MOCK_LOG_FILE="$log_file" \
  "$sync_script" --verify-only --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$state_file")"
grep -Fq 'Verified 14 Rex appearance actions' <<<"$out" \
  || fail "verify-only reports verified action count"
[[ ! -s "$log_file" ]] || fail "verify-only does not invoke rex do"
[[ ! -e "$state_file" ]] || fail "verify-only does not create state file"

out="$(MOCK_ACTIONS_FILE="$test_root/actions-valid.json" MOCK_LOG_FILE="$log_file" \
  "$sync_script" --dry-run --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$state_file")"
grep -Fq 'import theme TokyoNight-Ghostty' <<<"$out" \
  || fail "dry-run reports planned theme import"
[[ ! -s "$log_file" ]] || fail "dry-run does not invoke rex do"
[[ ! -e "$state_file" ]] || fail "dry-run does not create state file"

# 5. Remote Control disabled: optional mode skips cleanly without recording state, strict fails.
: >"$log_file"
out="$(MOCK_ACTIONS_FILE="$test_root/actions-valid.json" MOCK_LOG_FILE="$log_file" MOCK_REMOTE_CONTROL_OFF=1 \
  "$sync_script" --optional --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$state_file")"
grep -Fq 'Remote Control is disabled in Rex.app' <<<"$out" \
  || fail "optional mode explains Remote Control requirement"
[[ ! -e "$state_file" ]] || fail "Remote Control failure does not record imported theme state"

if MOCK_ACTIONS_FILE="$test_root/actions-valid.json" MOCK_LOG_FILE="$log_file" MOCK_REMOTE_CONTROL_OFF=1 \
  "$sync_script" --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$state_file" >/dev/null 2>&1; then
  fail "strict mode fails when Remote Control is disabled"
fi

# 6. First sync imports theme once, selects dark palette, and applies all 12 settings.
: >"$log_file"
out="$(MOCK_ACTIONS_FILE="$test_root/actions-valid.json" MOCK_LOG_FILE="$log_file" MOCK_CLIENT_ID="client:session-1" \
  "$sync_script" --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$state_file")"
grep -Fq 'theme: TokyoNight-Ghostty [imported], 12 settings applied' <<<"$out" \
  || fail "first sync imports theme and applies all 12 settings"
[[ -f "$state_file" ]] || fail "first sync creates state file"
[[ "$(file_mode "$state_file")" == "600" ]] || fail "state file has 0600 permissions"
[[ "$(grep -c $'\tclient\.theme\.import\t' "$log_file")" == 1 ]] \
  || fail "first sync calls client.theme.import exactly once"
grep -Fq $'\tclient.setting.themes.dark.palette\t{"value":"TokyoNight-Ghostty"}' "$log_file" \
  || fail "first sync selects dark theme palette"
grep -Fq $'\tclient.setting.interface.appearance.style\t{"value":"classic"}' "$log_file" \
  || fail "first sync sets classic interface style"
grep -Fq $'\tclient.setting.interface.panes.density\t{"value":"compact"}' "$log_file" \
  || fail "first sync sets compact panes"
grep -Fq $'\tclient.setting.interface.panes.headers\t{"value":"hidden"}' "$log_file" \
  || fail "first sync hides pane headers"
grep -Fq $'\tclient.setting.interface.active_panes.active_border\t{"value":false}' "$log_file" \
  || fail "first sync disables active pane borders"
grep -Fq $'\tclient.setting.interface.pane_padding.horizontal\t{"value":20}' "$log_file" \
  || fail "first sync sets horizontal padding to 20"
grep -Fq $'\tclient.setting.interface.pane_padding.vertical\t{"value":5}' "$log_file" \
  || fail "first sync sets vertical padding to 5"
grep -Fq $'\tclient.setting.terminal.typography.font\t{"value":"JetBrains Mono"}' "$log_file" \
  || fail "first sync sets JetBrains Mono font"
grep -Fq $'\tclient.setting.terminal.typography.size\t{"value":13}' "$log_file" \
  || fail "first sync sets font size 13"
grep -Fq $'\tclient.setting.terminal.cursor.blink\t{"value":"normal"}' "$log_file" \
  || fail "first sync enables normal cursor blink"

# 7. Second sync (even after Rex.app restarts with a new client_id) avoids duplicate theme import!
: >"$log_file"
out="$(MOCK_ACTIONS_FILE="$test_root/actions-valid.json" MOCK_LOG_FILE="$log_file" MOCK_CLIENT_ID="client:session-2" \
  "$sync_script" --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$state_file")"
grep -Fq 'theme: TokyoNight-Ghostty [reused], 12 settings applied' <<<"$out" \
  || fail "second sync reuses already imported theme"
if grep -Fq $'\tclient.theme.import\t' "$log_file"; then
  fail "second sync must not re-import theme (avoids duplicate theme imports)"
fi
[[ "$(wc -l <"$log_file" | tr -d ' ')" == 13 ]] \
  || fail "second sync invokes only palette selection + 12 settings (no duplicate import)"

# 8. If the user manually deleted the custom theme in Rex UI, sync re-imports once cleanly.
: >"$log_file"
reimport_marker="$test_root/reimported.marker"
out="$(MOCK_ACTIONS_FILE="$test_root/actions-valid.json" MOCK_LOG_FILE="$log_file" MOCK_THEME_DELETED=1 MOCK_IMPORTED_MARKER="$reimport_marker" \
  "$sync_script" --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$state_file")"
grep -Fq 'theme: TokyoNight-Ghostty [re-imported], 12 settings applied' <<<"$out" \
  || fail "sync recovers when a previously imported theme was removed in Rex UI"
[[ "$(grep -c $'\tclient\.theme\.import\t' "$log_file")" == 1 ]] \
  || fail "recovery imports missing theme exactly once"

# 9. Fresh state when theme already exists in Rex handles 'already exists' without duplicating or failing.
rm -f "$state_file"
: >"$log_file"
out="$(MOCK_ACTIONS_FILE="$test_root/actions-valid.json" MOCK_LOG_FILE="$log_file" MOCK_THEME_EXISTS=1 \
  "$sync_script" --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$state_file")"
grep -Fq 'theme: TokyoNight-Ghostty [already-imported], 12 settings applied' <<<"$out" \
  || fail "fresh state handles pre-existing theme without failing"

# Subsequent run with that recorded state does not call client.theme.import again.
: >"$log_file"
MOCK_ACTIONS_FILE="$test_root/actions-valid.json" MOCK_LOG_FILE="$log_file" \
  "$sync_script" --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$state_file" >/dev/null
if grep -Fq $'\tclient.theme.import\t' "$log_file"; then
  fail "subsequent sync skips import after recording pre-existing theme"
fi

# 10. Works under a minimal Home Manager activation PATH without awk or grep.
minimal_bin="$test_root/minimal-bin"
mkdir -p "$minimal_bin"
for util in bash basename cat chmod cp date dirname mkdir mktemp mv rm touch; do
  util_path="$(command -v "$util")"
  ln -s "$util_path" "$minimal_bin/$util"
done
if command -v sha256sum >/dev/null 2>&1; then
  ln -s "$(command -v sha256sum)" "$minimal_bin/sha256sum"
elif command -v shasum >/dev/null 2>&1; then
  ln -s "$(command -v shasum)" "$minimal_bin/shasum"
fi
: >"$log_file"
out="$(PATH="$minimal_bin" MOCK_ACTIONS_FILE="$test_root/actions-valid.json" MOCK_LOG_FILE="$log_file" MOCK_REMOTE_CONTROL_OFF=1 \
  "$sync_script" --optional --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$test_root/minimal-state.json")"
grep -Fq 'Remote Control is disabled in Rex.app' <<<"$out" \
  || fail "optional sync works under minimal Home Manager activation PATH without awk or grep"

: >"$log_file"
out="$(PATH="$minimal_bin" MOCK_ACTIONS_FILE="$test_root/actions-valid.json" MOCK_LOG_FILE="$log_file" \
  "$sync_script" --jq-bin "$jq_bin" --rex-bin "$mock_bin/rex" --config "$appearance_config" --state-file "$test_root/minimal-state.json")"
grep -Fq 'theme: TokyoNight-Ghostty [imported], 12 settings applied' <<<"$out" \
  || fail "full sync works under minimal Home Manager activation PATH without awk or grep"

# 11. Flake app script delegates properly from repo root.
out="$(cd "$repo_root" && MOCK_ACTIONS_FILE="$test_root/actions-valid.json" MOCK_LOG_FILE="$log_file" \
  bash "$app_script" --verify-only --rex-bin "$mock_bin/rex" --state-file "$state_file")"
grep -Fq 'Verified 14 Rex appearance actions' <<<"$out" \
  || fail "scripts/apps/sync-rex-appearance.sh delegates to sync-rex-appearance.sh"

# 11. Documentation mentions key files, actions, and commands.
grep -Fq 'config/rex/appearance.json' "$rex_readme" \
  || fail "config/rex/README.md documents config/rex/appearance.json"
grep -Fq 'config/rex/themes/TokyoNight-Ghostty' "$rex_readme" \
  || fail "config/rex/README.md documents config/rex/themes/TokyoNight-Ghostty"
grep -Fq 'Remote Control' "$rex_readme" \
  || fail "config/rex/README.md documents the Remote Control requirement"
grep -Fq 'nix run "path:$PWD#sync-rex-appearance"' "$rex_readme" \
  || fail "config/rex/README.md documents the sync-rex-appearance command"

printf 'ok: Rex configuration and appearance sync tests\n'
