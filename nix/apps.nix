{
  pkgs,
  homeManager,
  nixDarwin,
  homeConfigurationName,
}:

let
  system = pkgs.stdenv.hostPlatform.system;
  homeManagerBin = "${homeManager.packages.${system}.home-manager}/bin/home-manager";
  darwinRebuildBin = "${nixDarwin.packages.${system}.darwin-rebuild}/bin/darwin-rebuild";
  flakeRef = "path:$PWD#${homeConfigurationName}";
  appDescriptions = {
    build = "Build the Home Manager configuration for this repo";
    check = "Run flake checks for this repo";
    darwin-switch = "Apply the nix-darwin and Home Manager configuration";
    disk = "Audit disk usage and clean caches or temporary files (use -- help for options)";
    export-vscode-extensions = "Review and add installed VS Code extensions to the manifest";
    fmt = "Format Nix files for this repo";
    help = "List available Nix flake commands";
    install-vscode-extensions = "Install missing VS Code extensions from the manifest";
    switch = "Apply the Home Manager configuration for this repo";
    sync-rex-appearance = "Sync declarative Rex appearance settings to a connected macOS client";
    update = "Update flake inputs, show revisions, and apply the Home Manager configuration";
  };
  commandNames = builtins.attrNames appDescriptions;
  commandWidth = builtins.foldl' (
    width: name:
    let
      nameWidth = builtins.stringLength "nix run .#${name}";
    in
    if nameWidth > width then nameWidth else width
  ) 0 commandNames;
  helpCommandList = builtins.concatStringsSep "\n" (
    builtins.map (
      name:
      let
        command = "nix run .#${name}";
        padding = pkgs.lib.concatStrings (
          pkgs.lib.genList (_: " ") (commandWidth - builtins.stringLength command + 2)
        );
      in
      "  ${command}${padding}${appDescriptions.${name}}"
    ) commandNames
  );
  mkScript =
    name: file: substitutions:
    pkgs.writeShellScript name (
      builtins.replaceStrings (builtins.map (key: "@${key}@") (
        builtins.attrNames substitutions
      )) (builtins.attrValues substitutions) (builtins.readFile file)
    );
in
{
  build = {
    type = "app";
    program = toString (
      mkScript "build" ../scripts/apps/build.sh {
        HOME_MANAGER_BIN = homeManagerBin;
        FLAKE_REF = flakeRef;
      }
    );
    meta.description = appDescriptions.build;
  };

  check = {
    type = "app";
    program = toString (mkScript "check" ../scripts/apps/check.sh { });
    meta.description = appDescriptions.check;
  };

  disk = {
    type = "app";
    program = toString (
      mkScript "disk" ../scripts/apps/disk.sh {
        PYTHON_BIN = "${pkgs.python3}/bin/python3";
        TMP_SCRIPT = toString (
          pkgs.writeText "disk_tmp.py" (builtins.readFile ../scripts/apps/disk_tmp.py)
        );
        UV_BIN = "${pkgs.uv}/bin/uv";
      }
    );
    meta.description = appDescriptions.disk;
  };

  export-vscode-extensions = {
    type = "app";
    program = toString (
      mkScript "export-vscode-extensions" ../scripts/apps/export-vscode-extensions.sh { }
    );
    meta.description = appDescriptions.export-vscode-extensions;
  };

  fmt = {
    type = "app";
    program = toString (
      mkScript "fmt" ../scripts/apps/fmt.sh {
        NIXFMT_BIN = "${pkgs.nixfmt}/bin/nixfmt";
      }
    );
    meta.description = appDescriptions.fmt;
  };

  help = {
    type = "app";
    program = toString (
      mkScript "help" ../scripts/apps/help.sh {
        APP_COMMANDS = helpCommandList;
      }
    );
    meta.description = appDescriptions.help;
  };

  install-vscode-extensions = {
    type = "app";
    program = toString (
      mkScript "install-vscode-extensions" ../scripts/apps/install-vscode-extensions.sh { }
    );
    meta.description = appDescriptions.install-vscode-extensions;
  };

  switch = {
    type = "app";
    program = toString (
      mkScript "switch" ../scripts/apps/switch.sh {
        HOME_MANAGER_BIN = homeManagerBin;
        FLAKE_REF = flakeRef;
        NIX_STORE_DIR = builtins.storeDir;
      }
    );
    meta.description = appDescriptions.switch;
  };

  sync-rex-appearance = {
    type = "app";
    program = toString (
      mkScript "sync-rex-appearance" ../scripts/apps/sync-rex-appearance.sh {
        JQ_BIN = "${pkgs.jq}/bin/jq";
      }
    );
    meta.description = appDescriptions."sync-rex-appearance";
  };

  darwin-switch = {
    type = "app";
    program = toString (
      mkScript "darwin-switch" ../scripts/apps/darwin-switch.sh {
        DARWIN_REBUILD_BIN = darwinRebuildBin;
        HOME_CONFIGURATION_NAME = homeConfigurationName;
      }
    );
    meta.description = appDescriptions."darwin-switch";
  };

  update = {
    type = "app";
    program = toString (mkScript "update" ../scripts/apps/update.sh { });
    meta.description = appDescriptions.update;
  };
}
