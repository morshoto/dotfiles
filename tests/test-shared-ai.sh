#!/usr/bin/env bash

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

[[ -d "$repo_root/ai/skills" ]] || fail "shared AI skills have a neutral source"
[[ ! -d "$repo_root/codex/skills" ]] || fail "Codex does not own shared skills"

grep -Fq '".codex/skills"' "$repo_root/nix/home/ai.nix" \
  || fail "Home Manager links Codex skills"
grep -Fq '".claude/skills"' "$repo_root/nix/home/ai.nix" \
  || fail "Home Manager links Claude skills"
grep -Fq '".gemini/config/skills"' "$repo_root/nix/home/ai.nix" \
  || fail "Home Manager links Antigravity skills"
grep -Fq '"${dotfilesDir}/ai/skills"' "$repo_root/nix/home/ai.nix" \
  || fail "all tool skill links use the neutral source"

[[ -f "$repo_root/ai/AGENTS.md" ]] || fail "shared AI instructions have a neutral source"
[[ -f "$repo_root/codex/AGENTS.md" ]] || fail "Codex instructions path remains"
[[ -L "$repo_root/codex/AGENTS.md" ]] || fail "Codex instructions symlink to shared source"
[[ "$(readlink "$repo_root/codex/AGENTS.md")" == "../ai/AGENTS.md" ]] \
  || fail "Codex instructions share the neutral AGENTS.md source"
grep -Fq '".codex/AGENTS.md"' "$repo_root/nix/home/ai.nix" \
  || fail "Home Manager links Codex instructions"
grep -Fq '".gemini/config/AGENTS.md"' "$repo_root/nix/home/ai.nix" \
  || fail "Home Manager links Antigravity instructions"
grep -Fq '"${dotfilesDir}/ai/AGENTS.md"' "$repo_root/nix/home/ai.nix" \
  || fail "instruction links use the neutral source"

[[ -f "$repo_root/codex/rules/README.md" ]] || fail "Codex-specific rules remain"
[[ -f "$repo_root/ai/README.md" ]] || fail "shared AI layout is documented"

if git -C "$repo_root" rev-parse --is-inside-work-tree >/dev/null 2>&1 \
  && git -C "$repo_root" ls-files --error-unmatch codex/config.toml >/dev/null 2>&1; then
  fail "Codex auth configuration is not tracked"
fi

printf 'ok: shared AI configuration tests\n'
