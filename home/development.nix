# 命令行开发工具、项目环境与密钥管理。
{
  inputs,
  lib,
  pkgs,
  hostConfig,
  ...
}:
let
  # 一个 GHC 环境同时提供 ghci、runghc 和 shake；正式项目仍使用独立 devShell。
  haskellEnv = (pkgs.haskellPackages.ghcWithPackages.override { installDocumentation = false; }) (h: [
    h.shake
    h.vector
    h.random
    h.QuickCheck
  ]);
  languages = import ./editors/languages.nix { inherit pkgs hostConfig; };
in
{
  imports = [
    inputs.nixvim.homeModules.nixvim
    ./editors/nixvim.nix
  ];
  programs = {
    direnv = {
      enable = true;
      enableFishIntegration = false;
      nix-direnv.enable = true;
      silent = false;
    };
    # 容器内可能没有 direnv。
    fish.interactiveShellInit = lib.mkAfter ''
      if type -q direnv
          if not functions -q __direnv_export_eval
              direnv hook fish | source
          end
      end
    '';
    gpg = {
      enable = true;
      settings = {
        default-new-key-algo = "ed25519+cv25519";
        no-symkey-cache = true;
        trust-model = "tofu+pgp";
        with-fingerprint = true;
      };
    };
  };
  home.file.".gnupg/gpg-agent.conf".text = ''
    default-cache-ttl 1800
    max-cache-ttl 7200
  '';
  # 跨项目的手动实验工具；项目所需版本仍由各自 devShell 固定。
  home.packages = [
    haskellEnv
  ]
  ++ (with pkgs; [
    # Nix 打包、项目开发与部署
    nix-update
    nixdoc
    nix-init
    nix-prefetch
    nix-eval-jobs
    hydra-check
    flake-checker
    nix-melt
    nixos-anywhere
    devenv

    # 命令行编程助手
    opencode
    pi-coding-agent
    codex

    gcc
    gnumake
    cmake
    ninja
    meson
    pkg-config
    autoconf
    automake
    libtool
    nixfmt
    deadnix
    shellcheck
    tokei
    mold
    sccache
    hyperfine
    jless
    yq
    ouch
    bear
    cabal-install
    sops
    age
    pass
    pinentry-curses
  ])
  ++ languages.packages;
}
