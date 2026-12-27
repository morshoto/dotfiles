#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
skills="$root/ai/skills"
group="$skills/ml"
expected=(
  data-exploration data-leakage validation-design feature-engineering
  experiment-design experiment-execute experiment-review hillclimb
  error-analysis model-ensemble inference-optimization experiment-postmortem
)

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

[[ ! -e "$group/SKILL.md" ]] || fail "ml is a group"
for name in "${expected[@]}"; do
  file="$group/$name/SKILL.md"
  [[ -s "$file" && ! -L "$group/$name" ]] || fail "missing source for $name"
  grep -Fq "($name/SKILL.md)" "$group/README.md" || fail "missing catalog link for $name"
done

# Verify the short names, usable instructions and one-level discovery paths.
for file in "$group"/*/SKILL.md; do
  name="$(basename "$(dirname "$file")")"
  awk -v name="$name" '
    NR == 1 { if ($0 != "---") exit 1; next }
    !closed && $0 == "---" { closed = 1; next }
    !closed && /^name: / { names++; valid = ($0 == "name: " name) }
    !closed && /^description: [^[:space:]]/ { descriptions++ }
    closed && /[^[:space:]]/ { body = 1 }
    END { if (!(valid && names == 1 && descriptions == 1 && body)) exit 1 }
  ' "$file" || fail "invalid skill manifest for $name"
  [[ -L "$skills/$name" && "$(readlink "$skills/$name")" == "ml/$name" &&
    "$skills/$name/SKILL.md" -ef "$file" ]] || fail "broken discovery link for $name"
done

# Reject a new short name that shadows any other shared skill.
for file in "$skills"/*/SKILL.md; do
  name="$(sed -n '2,/^---$/s/^name: //p' "$file")"
  if [[ -n "$name" && -f "$group/$name/SKILL.md" ]]; then
    [[ "$file" -ef "$group/$name/SKILL.md" ]] || fail "skill name collision for $name"
  fi
done
printf 'ok: grouped ML skill discovery\n'
