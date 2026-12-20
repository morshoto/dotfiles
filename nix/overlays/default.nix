codexNixpkgs: final: _prev:
let
  source = builtins.fromJSON (builtins.readFile ../signed-codex-source.json);
  upstream = codexNixpkgs.legacyPackages.${final.stdenv.hostPlatform.system}.codex;
in
{
  codex =
    if final.stdenv.hostPlatform.system == "aarch64-darwin" then
      final.runCommand "codex-${source.version}" {
        nativeBuildInputs = [
          final.gnutar
          final.gzip
        ];
        src = final.fetchurl {
          url = "https://registry.npmjs.org/@openai/codex/-/codex-${source.version}-darwin-arm64.tgz";
          hash = source.hash;
        };
        inherit (source) version;
        meta = upstream.meta // {
          sourceProvenance = [ final.lib.sourceTypes.binaryNativeCode ];
        };
      } (builtins.readFile ../../scripts/install-signed-codex.sh)
    else
      upstream;
}
