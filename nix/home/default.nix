{ ... }:

{
  imports = [
    ./packages.nix
    ./dotfiles.nix
    ./rex.nix
    ./ghostty.nix
    ./git.nix
    ./shell.nix
    ./ai.nix
  ];

  programs.home-manager.enable = true;
}
