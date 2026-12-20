set -euo pipefail
mkdir -p "$out"
tar -xzf "$src" --strip-components=3 -C "$out" package/vendor/aarch64-apple-darwin
/usr/bin/codesign --verify --strict \
  -R='anchor apple generic and certificate leaf[subject.OU] = "2DC432GLL2"' \
  "$out/bin/codex"
/usr/bin/codesign --verify --strict \
  -R='anchor apple generic and certificate leaf[subject.OU] = "2DC432GLL2"' \
  "$out/bin/codex-code-mode-host"
