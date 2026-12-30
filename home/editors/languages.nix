# 编辑器共用的语言工具与工作区补全。
{ pkgs, hostConfig }:
let
  system = pkgs.stdenv.hostPlatform.system;
in
{
  packages = with pkgs; [
    rustfmt
    go
    rust-analyzer
    gopls
    basedpyright
    ruff
    clang-tools
    fortls
    fprettify
    lua-language-server
    stylua
    fish-lsp
    vtsls
    prettier
    vscode-langservers-extracted
    marksman
    texlab
    postgres-language-server
    neocmakelsp
    dockerfile-language-server
    lemminx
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
