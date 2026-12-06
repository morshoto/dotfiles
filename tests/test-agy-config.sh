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

portable_settings="$repo_root/config/agy/settings.json"
sync_script="$repo_root/scripts/sync-agy-settings.sh"

[[ -f "$portable_settings" ]] || fail "portable Antigravity CLI settings exist"
[[ -x "$sync_script" ]] || fail "Antigravity CLI settings sync script is executable"
[[ -f "$repo_root/config/agy/README.md" ]] || fail "Antigravity CLI configuration is documented"

cd "$repo_root"
nix eval --impure --raw --expr '
  let
    config = builtins.fromJSON (builtins.readFile ./config/agy/settings.json);
    expectedTopLevel = [
      "$schema"
      "agentMode"
      "altScreenMode"
      "colorScheme"
      "editor"
      "notifications"
      "pickerGrouping"
      "queuedMessages"
      "showFeedbackSurvey"
      "showTips"
      "toolPermission"
      "verbosity"
    ];
    actualTopLevel = builtins.sort builtins.lessThan (builtins.attrNames config);
    collectStrings = value:
      if builtins.isAttrs value then
        builtins.concatLists (builtins.map collectStrings (builtins.attrValues value))
      else if builtins.isList value then
        builtins.concatLists (builtins.map collectStrings value)
      else if builtins.isString value then
        [ value ]
      else
        [ ];
    hasHostPath = builtins.any
      (value: builtins.match ".*(/Users/|/home/|/nix/store/).*" value != null
        || builtins.match "^~/.*" value != null)
      (collectStrings config);
  in
    if actualTopLevel != expectedTopLevel then
      throw "portable agy settings must contain only reviewed portable keys"
    else if hasHostPath then
      throw "portable agy settings must not contain machine paths"
    else
      "ok"
' >/dev/null || fail "portable agy settings parse and contain only reviewed portable keys"

if git -C "$repo_root" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  if git -C "$repo_root" check-ignore -q config/agy/settings.json; then
    fail "portable agy settings file must not be ignored"
  fi
fi

grep -Fq '".gemini/config/skills"' "$repo_root/nix/home/ai.nix" \
  || fail "Home Manager links Antigravity shared skills"
grep -Fq '".gemini/config/AGENTS.md"' "$repo_root/nix/home/ai.nix" \
  || fail "Home Manager links Antigravity shared instructions"
grep -Fq '".gemini/antigravity-cli/portable.settings.json"' "$repo_root/nix/home/agy.nix" \
  || fail "Home Manager links portable Antigravity CLI settings"
grep -Fq 'sync-agy-settings.sh' "$repo_root/nix/home/agy.nix" \
  || fail "Home Manager activation syncs Antigravity CLI settings"

jq_bin="$(command -v jq)"
[[ -n "$jq_bin" ]] || fail "jq is available for agy settings sync tests"

test_home="$(mktemp -d)"
trap 'rm -rf "$test_home"' EXIT
target="$test_home/.gemini/antigravity-cli/settings.json"

# 1. Fresh install creates 0600 settings.json with portable defaults.
"$sync_script" "$jq_bin" "$portable_settings" "$target"
[[ -f "$target" && ! -L "$target" ]] || fail "sync creates a regular writable settings.json"
[[ "$(file_mode "$target")" == "600" ]] || fail "settings.json has 0600 permissions"
[[ "$("$jq_bin" -r '.agentMode' "$target")" == "accept-edits" ]] \
  || fail "fresh sync applies agentMode"
[[ "$("$jq_bin" -r '.colorScheme' "$target")" == "tokyo night" ]] \
  || fail "fresh sync applies colorScheme"
[[ "$("$jq_bin" -r '.editor' "$target")" == "code --wait" ]] \
  || fail "fresh sync applies editor"
[[ "$("$jq_bin" -r '.notifications' "$target")" == "true" ]] \
  || fail "fresh sync applies notifications"
[[ "$("$jq_bin" -r '.toolPermission' "$target")" == "always-proceed" ]] \
  || fail "fresh sync applies toolPermission"

# 2. Existing machine-local state is preserved while portable keys are updated.
cat >"$target" <<'JSON'
{
  "colorScheme": "dark",
  "gcp": {
    "location": "global",
    "project": "example-project"
  },
  "model": "Gemini 4 Neon (High)",
  "permissions": {
    "allow": ["command(git status)"]
  },
  "toolPermission": "request-review",
  "trustedWorkspaces": ["/tmp/example-workspace"]
}
JSON
chmod 600 "$target"

"$sync_script" "$jq_bin" "$portable_settings" "$target"
[[ "$(file_mode "$target")" == "600" ]] || fail "merged settings.json keeps 0600 permissions"
[[ "$("$jq_bin" -r '.colorScheme' "$target")" == "tokyo night" ]] \
  || fail "sync updates portable keys"
[[ "$("$jq_bin" -r '.agentMode' "$target")" == "accept-edits" ]] \
  || fail "sync updates agentMode"
[[ "$("$jq_bin" -r '.toolPermission' "$target")" == "always-proceed" ]] \
  || fail "sync updates toolPermission"
[[ "$("$jq_bin" -r '.model' "$target")" == "Gemini 4 Neon (High)" ]] \
  || fail "sync preserves selected model"
[[ "$("$jq_bin" -r '.gcp.project' "$target")" == "example-project" ]] \
  || fail "sync preserves gcp settings"
[[ "$("$jq_bin" -r '.trustedWorkspaces[0]' "$target")" == "/tmp/example-workspace" ]] \
  || fail "sync preserves trustedWorkspaces"
[[ "$("$jq_bin" -r '.permissions.allow[0]' "$target")" == "command(git status)" ]] \
  || fail "sync preserves local permissions"

cp "$target" "$target.expected"
"$sync_script" "$jq_bin" "$portable_settings" "$target"
cmp -s "$target.expected" "$target" || fail "repeated sync is idempotent"

# 3. Dry run does not modify existing settings.json.
cat >"$target" <<'JSON'
{"colorScheme": "solarized dark"}
JSON
DRY_RUN=1 "$sync_script" "$jq_bin" "$portable_settings" "$target" >/dev/null
[[ "$("$jq_bin" -r '.colorScheme' "$target")" == "solarized dark" ]] \
  || fail "dry run leaves existing settings.json untouched"

# 4. Corrupted JSON is backed up before writing clean merged settings.
printf '{not valid json\n' >"$target"
"$sync_script" "$jq_bin" "$portable_settings" "$target"
[[ -f "${target}.hm-backup" ]] || fail "corrupted settings.json is backed up"
[[ "$("$jq_bin" -r '.colorScheme' "$target")" == "tokyo night" ]] \
  || fail "corrupted settings.json is replaced with valid portable settings"

grep -Fq 'config/agy/settings.json' "$repo_root/config/agy/README.md" \
  || fail "agy docs name the tracked portable settings source"
grep -Fq 'agy --settings' "$repo_root/config/agy/README.md" \
  || fail "agy docs explain explicit --settings usage"
grep -Fq 'nix run "path:$PWD#switch"' "$repo_root/config/agy/README.md" \
  || fail "agy docs explain applying via Home Manager"

printf 'ok: Antigravity CLI configuration tests\n'
