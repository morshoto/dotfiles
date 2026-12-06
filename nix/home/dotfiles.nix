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
}
