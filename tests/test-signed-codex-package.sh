#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
test_root="$(mktemp -d)"
trap 'rm -rf "$test_root"' EXIT
mkdir -p "$test_root/package/vendor/aarch64-apple-darwin/bin" "$test_root/out"
cp /usr/bin/true "$test_root/package/vendor/aarch64-apple-darwin/bin/codex"
cp /usr/bin/true "$test_root/package/vendor/aarch64-apple-darwin/bin/codex-code-mode-host"
tar -czf "$test_root/untrusted.tgz" -C "$test_root" package
if src="$test_root/untrusted.tgz" out="$test_root/out" \
  bash "$repo_root/scripts/install-signed-codex.sh" >/dev/null 2>&1; then
  echo 'An executable without the OpenAI signing identity must be rejected' >&2
  exit 1
fi
printf 'ok: signed Codex package verification tests\n'
