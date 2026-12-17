{
  pkgs,
  hostConfig,
  lib,
  ...
}:
let
  languages = import ./languages.nix { inherit pkgs hostConfig; };
  web = {
    language_servers = [
      "vtsls"
      "!typescript-language-server"
      "..."
    ];
    formatter.external = {
      command = lib.getExe pkgs.prettier;
      arguments = [
        "--stdin-filepath"
        "{buffer_path}"
      ];
    };
  };
in
{
  programs.zed-editor = {
    enable = true;
    extensions = [
      "nix"
      "haskell"
      "typst"
      "yaml"
      "toml"
      "basedpyright"
      "fortran"
      "lua"
      "fish"
      "zig"
      "html"
      "scss"
      "marksman"
      "latex"
      "sql"
      "postgres-language-server"
      "neocmake"
      "dockerfile"
      "xml"
      "julia"
      "r"
      "ocaml"
      "glsl"
    ];
    userSettings = {
      load_direnv = "shell_hook";
      file_types."C++" = [
        "cu"
        "cuh"
      ];
      languages = {
        JavaScript = web;
        TypeScript = web;
        TSX = web;
        SCSS.language_servers = [ "vscode-css-language-server" ];
        Dockerfile.language_servers = [ "dockerfile-language-server" ];
        Lua.formatter.external = {
          command = lib.getExe pkgs.stylua;
          arguments = [ "-" ];
        };
        Fortran.formatter.external = {
          command = lib.getExe pkgs.fprettify;
          arguments = [ "-" ];
        };
        Fish.formatter.external.command = "fish_indent";
        Nix = {
          tab_size = 2;
          hard_tabs = false;
          format_on_save = "on";
          formatter = {
            external = {
              command = lib.getExe pkgs.nixfmt;
              arguments = [ ];
            };
          };
          language_servers = [
            "nixd"
            "!nil"
          ];
        };
        Rust = {
          tab_size = 4;
          hard_tabs = false;
          format_on_save = "on";
          formatter = "language_server";
        };
        Go = {
          tab_size = 4;
          hard_tabs = true;
          format_on_save = "on";
          formatter = "language_server";
        };
        Python = {
          tab_size = 4;
          hard_tabs = false;
          format_on_save = "on";
          language_servers = [
            "basedpyright"
            "ruff"
          ];
          formatter = {
            language_server = {
              name = "ruff";
            };
          };
        };
        C = {
          tab_size = 4;
          hard_tabs = false;
          format_on_save = "on";
          language_servers = [ "clangd" ];
          formatter = "language_server";
        };
        "C++" = {
          tab_size = 4;
          hard_tabs = false;
          format_on_save = "on";
          language_servers = [ "clangd" ];
          formatter = "language_server";
        };
        Typst = {
          tab_size = 2;
          hard_tabs = false;
          format_on_save = "on";
          language_servers = [ "tinymist" ];
          formatter = "language_server";
        };
        Haskell = {
          tab_size = 2;
          hard_tabs = false;
          format_on_save = "on";
          language_servers = [ "hls" ];
          formatter = "language_server";
        };
        "Shell Script" = {
          tab_size = 2;
          hard_tabs = false;
          language_servers = [ "bash-language-server" ];
        };
        YAML = {
          tab_size = 2;
          hard_tabs = false;
          format_on_save = "on";
          language_servers = [ "yaml-language-server" ];
        };
        TOML = {
          tab_size = 2;
          hard_tabs = false;
          format_on_save = "on";
          language_servers = [ "taplo" ];
          formatter = "language_server";
        };
      };
      lsp = {
        fortls.binary.path = lib.getExe pkgs.fortls;
        lua-language-server.binary.path = lib.getExe pkgs.lua-language-server;
        zls.binary.path = lib.getExe pkgs.zls;
        vtsls.binary = {
          path = lib.getExe pkgs.vtsls;
          arguments = [ "--stdio" ];
        };
        marksman.binary = {
          path = lib.getExe pkgs.marksman;
          arguments = [ "server" ];
        };
        texlab.binary.path = lib.getExe pkgs.texlab;
        postgres-language-server.binary = {
          path = lib.getExe pkgs.postgres-language-server;
          arguments = [ "lsp-proxy" ];
        };
        cmake.binary = {
          path = lib.getExe pkgs.neocmakelsp;
          arguments = [ "stdio" ];
        };
        dockerfile-language-server.binary = {
          path = lib.getExe pkgs.dockerfile-language-server;
          arguments = [ "--stdio" ];
        };
        lemminx.binary.path = lib.getExe pkgs.lemminx;
        r_language_server.binary = {
          path = lib.getExe' languages.r "R";
          arguments = [
            "--slave"
            "-e"
            "languageserver::run()"
          ];
        };
        ocamllsp.binary.path = lib.getExe' pkgs.ocamlPackages.ocaml-lsp "ocamllsp";
        glsl_analyzer.binary.path = lib.getExe pkgs.glsl_analyzer;
        rust-analyzer.binary.path = lib.getExe pkgs.rust-analyzer;
        gopls.binary.path = lib.getExe pkgs.gopls;
        basedpyright.binary = {
          path = lib.getExe' pkgs.basedpyright "basedpyright-langserver";
          arguments = [ "--stdio" ];
        };
        ruff.binary = {
          path = lib.getExe pkgs.ruff;
          arguments = [ "server" ];
        };
        clangd.binary.path = lib.getExe' pkgs.clang-tools "clangd";
        tinymist.binary.path = lib.getExe pkgs.tinymist;
        # 让项目的 direnv 优先提供与 GHC 匹配的 HLS。
        hls = {
          binary.path = null;
          settings.haskell.formattingProvider = "fourmolu";
        };
        bash-language-server.binary = {
          path = lib.getExe pkgs.bash-language-server;
          arguments = [ "start" ];
        };
        yaml-language-server.binary = {
          path = lib.getExe pkgs.yaml-language-server;
          arguments = [ "--stdio" ];
        };
        taplo.binary = {
          path = lib.getExe pkgs.taplo;
          arguments = [
            "lsp"
            "stdio"
          ];
        };
        nixd.settings = languages.nixd;
      };
    };
  };
}
