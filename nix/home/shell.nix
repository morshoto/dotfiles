{ config, dotfilesDir, ... }:

let
  mkOutOfStoreSymlink = config.lib.file.mkOutOfStoreSymlink;
in
{
  home.file.".config/zsh".source = mkOutOfStoreSymlink "${dotfilesDir}/config/zsh";
  home.file.".p10k.zsh".source = mkOutOfStoreSymlink "${dotfilesDir}/config/zsh/p10k.zsh";
  home.file.".config/fish".source = mkOutOfStoreSymlink "${dotfilesDir}/config/fish";

  home.sessionPath = [ "$HOME/.local/bin" ];

  programs.zsh = {
    enable = true;
    dotDir = config.home.homeDirectory;

    initContent = builtins.readFile ../../config/zsh/init.zsh;
  };

  programs.zoxide.enable = true;
  programs.fzf.enable = true;
}
