{ pkgs }:

let
  hasTfenv = pkgs ? tfenv;
  terraformPackages = if hasTfenv then [ pkgs.tfenv ] else [ pkgs.terraform ];
  pandocLua = pkgs.pandoc.overrideAttrs (oldAttrs: {
    pname = "pandoc-with-lua";
    configureFlags = (oldAttrs.configureFlags or [ ]) ++ [
      "-f"
      "lua"
    ];
  });
  agentBrowser = pkgs.stdenv.mkDerivation {
    pname = "agent-browser";
    version = "0.33.2";

    src = pkgs.fetchurl {
      url = "https://github.com/vercel-labs/agent-browser/releases/download/v0.33.2/agent-browser-darwin-arm64";
      hash = "sha256-y7UXkCvKo7emOE/Z8l3SdNo98rtqO6nD6FgG14ITwms=";
    };

    dontUnpack = true;

    installPhase = builtins.readFile ../scripts/install-agent-browser.sh;
  };

  gitstatus = pkgs.stdenvNoCC.mkDerivation rec {
    pname = "gitstatus-simnalamburt";
    version = "1.5.5+simnalamburt.17.g70a9b77";

    src = pkgs.fetchurl {
      url = "https://github.com/simnalamburt/homebrew-x/releases/download/gitstatus-${version}/gitstatus-${version}.arm64_sequoia.bottle.tar.gz";
      hash = "sha256-FK4rEPgkVIWQE5W/Lw5DVkFLRxMD5Xl6KK3vF4iMn0Q=";
    };

    installPhase = builtins.readFile ../scripts/install-gitstatus.sh;
    meta.platforms = [ "aarch64-darwin" ];
  };

  packageList =
    (with pkgs; [
      git
      delta
      git-lfs
      gitstatus
      codex
      curl
      nodejs_22
      pnpm
      agentBrowser
      google-cloud-sql-proxy
      cocoapods
      diff-pdf
      ffmpeg
      fvm
      gh
      ghq
      go
      golangci-lint
      graphviz
      jdk17
      jetbrains-mono
      kubectl
      lazygit
      lftp
      kaggle
      llvmPackages.openmp
      maven
      pandocLua
      pdftk
      postgresql_16
      poppler-utils
      python311
      pyenv
      qpdf
      stripe-cli
      ripgrep
      tree
      yq-go
    ])
    ++ terraformPackages;
in
{
  inherit gitstatus packageList;

  packageBundle = pkgs.buildEnv {
    name = "dotfiles-pkg";
    pathsToLink = [
      "/bin"
      "/share"
    ];
    paths = packageList;
  };
}
