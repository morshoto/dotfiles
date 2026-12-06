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
  home.file.".config/rex/init.lua".source = mkOutOfStoreSymlink "${dotfilesDir}/config/rex/init.lua";
  home.file.".config/rex/appearance.json".source =
    mkOutOfStoreSymlink "${dotfilesDir}/config/rex/appearance.json";
  home.file.".config/rex/themes/TokyoNight-Ghostty".source =
    mkOutOfStoreSymlink "${dotfilesDir}/config/rex/themes/TokyoNight-Ghostty";

  # Apply declarative Rex client appearance via official `rex do` actions when a
  # macOS Rex client with Remote Control enabled is connected, skipping cleanly
  # in headless or offline environments.
  home.activation.syncRexAppearance = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    "DRY_RUN=\${DRY_RUN+1} ${pkgs.bash}/bin/bash ${../../scripts/sync-rex-appearance.sh} --optional --jq-bin ${pkgs.jq}/bin/jq --config ${lib.escapeShellArg "${dotfilesDir}/config/rex/appearance.json"}"
  );
}
