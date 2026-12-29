{ pkgs, ... }:

let
  packageSet = import ../packages.nix { inherit pkgs; };
in
{
  home.packages = packageSet.packageList;
  home.sessionVariables.GITSTATUS_DAEMON = "${packageSet.gitstatus}/bin/gitstatusd";
}
