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
  xdg.enable = true;

  home.file.".config/zsh".source = mkOutOfStoreSymlink "${dotfilesDir}/zsh";
  home.file.".p10k.zsh".source = mkOutOfStoreSymlink "${dotfilesDir}/zsh/p10k.zsh";
  home.file.".config/fish".source = mkOutOfStoreSymlink "${dotfilesDir}/fish";
  home.file."Library/Application Support/com.mitchellh.ghostty/config".source =
    mkOutOfStoreSymlink "${dotfilesDir}/ghostty/config";
  home.file.".config/rex/init.lua".source = mkOutOfStoreSymlink "${dotfilesDir}/rex/init.lua";
  home.file.".config/rex/appearance.json".source =
    mkOutOfStoreSymlink "${dotfilesDir}/rex/appearance.json";
  home.file.".config/rex/themes/TokyoNight-Ghostty".source =
    mkOutOfStoreSymlink "${dotfilesDir}/rex/themes/TokyoNight-Ghostty";

  # Apply declarative Rex client appearance via official `rex do` actions when a
  # macOS Rex client with Remote Control enabled is connected, skipping cleanly
  # in headless or offline environments.
  home.activation.syncRexAppearance = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    "DRY_RUN=\${DRY_RUN+1} ${pkgs.bash}/bin/bash ${../../scripts/sync-rex-appearance.sh} --optional --jq-bin ${pkgs.jq}/bin/jq --config ${lib.escapeShellArg "${dotfilesDir}/rex/appearance.json"}"
  );
}
