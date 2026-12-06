{
  config,
  dotfilesDir,
  lib,
  pkgs,
  ...
}:

let
  mkOutOfStoreSymlink = config.lib.file.mkOutOfStoreSymlink;
in
{
  # Expose the portable Antigravity CLI settings profile for explicit `--settings` runs.
  home.file.".gemini/antigravity-cli/portable.settings.json".source =
    mkOutOfStoreSymlink "${dotfilesDir}/config/agy/settings.json";

  # Merge portable preferences into ~/.gemini/antigravity-cli/settings.json while
  # preserving machine-local state (trustedWorkspaces, model, gcp, permissions)
  # and keeping the file writable for agy's atomic saves.
  home.activation.syncAgySettings = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    "DRY_RUN=\${DRY_RUN+1} ${pkgs.bash}/bin/bash ${../../scripts/sync-agy-settings.sh} ${pkgs.jq}/bin/jq ${lib.escapeShellArg "${dotfilesDir}/config/agy/settings.json"} \"$HOME/.gemini/antigravity-cli/settings.json\""
  );
}
