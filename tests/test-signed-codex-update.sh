#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
test_root="$(mktemp -d)"
trap 'rm -rf "$test_root"' EXIT
mkdir -p "$test_root/bin" "$test_root/repo/nix"
printf '{"version":"0.169.0","hash":"sha256-old"}\n' > "$test_root/repo/nix/signed-codex-source.json"

cat > "$test_root/bin/nix" <<'MOCK'
#!/usr/bin/env bash
case "$1" in
  eval)
    case "$*" in
      *codexNixpkgs*) printf '%s' "$MOCK_VERSION" ;;
      *) printf '%s' "$MOCK_OLD_VERSION" ;;
    esac
    ;;
  hash) printf '%s' 'sha256-new' ;;
  *) exit 1 ;;
esac
MOCK
cat > "$test_root/bin/nix-prefetch-url" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_LOG"
if [[ "${MOCK_PREFETCH_FAILURE:-0}" != 0 ]]; then exit 17; fi
printf '%s' 'base32hash'
MOCK
chmod +x "$test_root/bin/nix" "$test_root/bin/nix-prefetch-url"
export PATH="$test_root/bin:$PATH" MOCK_LOG="$test_root/prefetch.log"
export MOCK_VERSION=0.169.0 MOCK_OLD_VERSION=0.169.0
cd "$test_root/repo"
bash "$repo_root/scripts/update-signed-codex.sh" >/dev/null
[[ ! -e "$MOCK_LOG" ]] || { echo 'unchanged version should not fetch' >&2; exit 1; }

export MOCK_VERSION=0.170.0
bash "$repo_root/scripts/update-signed-codex.sh" >/dev/null
grep -Fq 'codex-0.170.0-darwin-arm64.tgz' "$MOCK_LOG"
grep -Fq '"version": "0.170.0"' nix/signed-codex-source.json
grep -Fq '"hash": "sha256-new"' nix/signed-codex-source.json

cp nix/signed-codex-source.json "$test_root/expected.json"
export MOCK_VERSION=0.171.0 MOCK_PREFETCH_FAILURE=1
if bash "$repo_root/scripts/update-signed-codex.sh" >/dev/null 2>&1; then
  echo 'failed prefetch must fail the update' >&2; exit 1
fi
cmp "$test_root/expected.json" nix/signed-codex-source.json
printf 'ok: signed Codex update tests\n'
