{ config, dotfilesDir, ... }:

let
  mkOutOfStoreSymlink = config.lib.file.mkOutOfStoreSymlink;
in
{
  home.file."Library/Application Support/com.mitchellh.ghostty/config".source =
    mkOutOfStoreSymlink "${dotfilesDir}/config/ghostty/config";
}
