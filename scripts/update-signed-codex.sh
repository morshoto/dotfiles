#!/usr/bin/env bash
set -euo pipefail

source_file="$PWD/nix/signed-codex-source.json"
new_version="$(nix eval --raw --impure --expr '
  (builtins.getFlake ("path:" + builtins.getEnv "PWD")).inputs.codexNixpkgs
    .legacyPackages.aarch64-darwin.codex.version
')"
if [[ ! "$new_version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  printf 'Unsupported Codex version: %s\n' "$new_version" >&2
  exit 1
fi
old_version="$(nix eval --raw --impure --expr '
  (builtins.fromJSON (builtins.readFile (builtins.toPath (builtins.getEnv "PWD" + "/nix/signed-codex-source.json")))).version
')"
if [[ "$new_version" == "$old_version" ]]; then
  printf ' ✔ %-30s %s\n' 'Signed Codex' 'Up to date'
  exit 0
fi

url="https://registry.npmjs.org/@openai/codex/-/codex-${new_version}-darwin-arm64.tgz"
hash_base32="$(nix-prefetch-url --type sha256 "$url")"
hash_sri="$(nix hash convert --hash-algo sha256 --to sri "$hash_base32")"
temporary="$(mktemp "${source_file}.XXXXXX")"
trap 'rm -f "$temporary"' EXIT
printf '{\n  "version": "%s",\n  "hash": "%s"\n}\n' "$new_version" "$hash_sri" > "$temporary"
mv "$temporary" "$source_file"
printf ' ✔ %-30s %s -> %s\n' 'Signed Codex' "$old_version" "$new_version"
