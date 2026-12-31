{
  description = "dotfiles";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    codexNixpkgs.url = "github:nixos/nixpkgs/master";
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      codexNixpkgs,
      home-manager,
      nix-darwin,
      ...
    }:
    let
      lib = nixpkgs.lib;
      hostDefinitions = import ./nix/hosts;
      local = if builtins.pathExists ./nix/local.nix then import ./nix/local.nix else { };
      hostName = local.hostName or "apple-silicon";

      _validateHost =
        if builtins.hasAttr hostName hostDefinitions then
          null
        else
          throw "Unknown host '${hostName}'. Choose one of: ${builtins.concatStringsSep ", " (builtins.attrNames hostDefinitions)}";

      localOverrides = builtins.removeAttrs local [ "hostName" ];
      hosts = lib.mapAttrs (
        name: definition: if name == hostName then definition // localOverrides else definition
      ) hostDefinitions;

      mkPkgs =
        host:
        import nixpkgs {
          inherit (host) system;
          overlays = [ (import ./nix/overlays/default.nix codexNixpkgs) ];
          config = {
            allowUnfreePredicate = pkg: pkg.pname == "terraform";
          };
        };

      mkHomeModule = host: {
        imports = [ ./nix/home/default.nix ];
        home.username = host.username;
        home.homeDirectory = host.homeDirectory;
        home.stateVersion = "24.11";
      };

      mkHomeSpecialArgs = host: {
        username = host.username;
        homeDirectory = host.homeDirectory;
        dotfilesDir = host.dotfilesDir;
      };

      mkHomeConfiguration =
        _name: host:
        home-manager.lib.homeManagerConfiguration {
          pkgs = mkPkgs host;
          modules = [ (mkHomeModule host) ];
          extraSpecialArgs = mkHomeSpecialArgs host;
        };

      homeConfigurations = lib.mapAttrs mkHomeConfiguration hosts;
      darwinConfigurations = lib.mapAttrs (
        _name: host:
        nix-darwin.lib.darwinSystem {
          inherit (host) system;
          modules = [
            ./nix/darwin/default.nix
            home-manager.darwinModules.home-manager
            {
              system.primaryUser = host.username;
              users.users.${host.username}.home = host.homeDirectory;

              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                extraSpecialArgs = mkHomeSpecialArgs host;
                users.${host.username} = mkHomeModule host;
              };
            }
          ];
        }
      ) hosts;
      primaryHost = hosts.${hostName};
      primaryPkgs = mkPkgs primaryHost;
      packageSet = import ./nix/packages.nix { pkgs = primaryPkgs; };
      apps = import ./nix/apps.nix {
        pkgs = primaryPkgs;
        homeManager = home-manager;
        nixDarwin = nix-darwin;
        homeConfigurationName = hostName;
      };

      nixFormatCheck = primaryPkgs.runCommand "nix-format-check" {
        nativeBuildInputs = [ primaryPkgs.nixfmt ];
        src = ./.;
      } (builtins.readFile ./scripts/nix-format-check.sh);

      shellSyntaxCheck = primaryPkgs.runCommand "shell-syntax-check" {
        nativeBuildInputs = with primaryPkgs; [
          bash
          fish
          zsh
        ];
        src = ./.;
      } (builtins.readFile ./scripts/shell-syntax-check.sh);

      homeOutputs = homeConfigurations // {
        default = homeConfigurations.${hostName};
      };

      baseChecks = {
        home-manager-build = homeConfigurations.${hostName}.activationPackage;
        nix-format = nixFormatCheck;
        shell-syntax = shellSyntaxCheck;
      };

      repositoryTests = primaryPkgs.runCommand "repository-tests" {
        nativeBuildInputs = with primaryPkgs; [
          bash
          git
          jq
          nix
          python3
          yq-go
          zsh
        ];
        src = ./.;
        DOTFILES_IN_NIX_SANDBOX = "1";
        DOTFILES_HOME_HOSTS_JSON = builtins.toJSON (builtins.attrNames homeOutputs);
        DOTFILES_APPLE_HOME_SYSTEM = homeConfigurations.apple-silicon.pkgs.stdenv.hostPlatform.system;
        DOTFILES_ACTIVATION_DRV_PATH = builtins.unsafeDiscardStringContext homeOutputs.default.activationPackage.drvPath;
        DOTFILES_DARWIN_HOSTS_JSON = builtins.toJSON (builtins.attrNames darwinConfigurations);
        DOTFILES_APPLE_DARWIN_SYSTEM = darwinConfigurations.apple-silicon.pkgs.stdenv.hostPlatform.system;
        DOTFILES_FLAKE_CHECKS_JSON = builtins.toJSON (
          builtins.attrNames (baseChecks // { repository-tests = null; })
        );
      } (builtins.readFile ./scripts/repository-tests.sh);
    in
    assert _validateHost == null;
    {
      packages.${primaryHost.system} = {
        dotfiles-pkg = packageSet.packageBundle;
        default = packageSet.packageBundle;
      };

      devShells.${primaryHost.system}.default = import ./nix/devshell.nix { pkgs = primaryPkgs; };

      formatter.${primaryHost.system} = primaryPkgs.nixfmt;

      apps.${primaryHost.system} = apps;

      checks.${primaryHost.system} = baseChecks // {
        repository-tests = repositoryTests;
      };

      homeConfigurations = homeOutputs;

      inherit darwinConfigurations;
    };
}
