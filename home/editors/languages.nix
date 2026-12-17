# 编辑器共用的语言工具与工作区补全。
{ pkgs, hostConfig }:
let
  system = pkgs.stdenv.hostPlatform.system;
  r = pkgs.rWrapper.override {
    packages = with pkgs.rPackages; [
      languageserver
      lintr
      styler
    ];
  };
in
{
  inherit r;
  packages = with pkgs; [
    rustfmt
    go
    rust-analyzer
    gopls
    basedpyright
    ruff
    clang-tools
    haskell-language-server
    hlint
    fourmolu
    fortls
    fprettify
    lua-language-server
    stylua
    fish-lsp
    zig
    zls
    vtsls
    prettier
    vscode-langservers-extracted
    marksman
    texlab
    postgres-language-server
    neocmakelsp
    dockerfile-language-server
    lemminx
    julia-bin
    r
    ocamlPackages.ocaml-lsp
    ocamlPackages.ocamlformat
    glsl_analyzer
    bash-language-server
    yaml-language-server
    taplo
    tinymist
    shfmt
    nixd
  ];

  nixd = {
    formatting.command = [ "${pkgs.nixfmt}/bin/nixfmt" ];
    nixpkgs.expr = "import (builtins.getFlake \"${hostConfig.paths.configurationRepository}\").inputs.nixpkgs { system = \"${system}\"; }";
    options = {
      nixos.expr = "(builtins.getFlake \"${hostConfig.paths.configurationRepository}\").nixosConfigurations.${hostConfig.hostName}.options";
      home-manager.expr = "(builtins.getFlake \"${hostConfig.paths.configurationRepository}\").nixosConfigurations.${hostConfig.hostName}.options.home-manager.users.type.getSubOptions []";
    };
    eval.target = {
      args = [ "--impure" ];
      installable = ".#nixosConfigurations.${hostConfig.hostName}.config.system.build.toplevel";
    };
  };
}
