{ ... }:

{
  imports = [
    ./packages.nix
    ./agy.nix
    ./rex.nix
    ./ghostty.nix
    ./git.nix
    ./shell.nix
    ./ai.nix
  ];

  xdg.enable = true;
  programs.home-manager.enable = true;
}
