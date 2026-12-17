{
  pkgs,
  hostConfig,
  lib,
  ...
}:
let
  languages = import ./languages.nix { inherit pkgs hostConfig; };
in
{
  programs.vscode = {
    enable = true;
    # 扩展仅声明式安装，避免只读目录冲突。
    mutableExtensionsDir = false;
    profiles.default = {
      enableUpdateCheck = false;
      enableExtensionUpdateCheck = false;
      extensions = with pkgs.vscode-extensions; [
        jnoortheen.nix-ide
        christian-kohler.path-intellisense
        mkhl.direnv
        ms-ceintl.vscode-language-pack-zh-hans
        timonwong.shellcheck
        redhat.vscode-yaml
        tamasfe.even-better-toml
        usernamehw.errorlens
        eamodio.gitlens
        myriad-dreamin.tinymist
        justusadam.language-haskell
        haskell.haskell
        # Modern Fortran 依赖 cpptools，C/C++ 补全仍由 clangd 负责。
        ms-vscode.cpptools
        fortran-lang.linter-gfortran
        sumneko.lua
        ndonfris.fish-lsp
        ziglang.vscode-zig
        prettier.prettier-vscode
        james-yu.latex-workshop
        ms-vscode.cmake-tools
        docker.docker
        redhat.vscode-xml
        julialang.language-julia
        reditorsupport.r
        reditorsupport.r-syntax
        ocamllabs.ocaml-platform
        # 锁定的 Nixpkgs 未收录这两个客户端，固定 Open VSX 发布包。
        (pkgs.vscode-utils.buildVscodeExtension {
          pname = "postgrestools";
          version = "1.4.0";
          vscodeExtPublisher = "Supabase";
          vscodeExtName = "postgrestools";
          vscodeExtUniqueId = "supabase.postgrestools";
          src = pkgs.fetchurl {
            url = "https://open-vsx.org/api/supabase/postgrestools/1.4.0/file/supabase.postgrestools-1.4.0.vsix";
            hash = "sha256-cz552tssmaw4ti0VlQJ3UJj8niH/5CYaWowqoQs62TA=";
          };
        })
        (pkgs.vscode-utils.buildVscodeExtension {
          pname = "glsl-intellisense";
          version = "0.4.0";
          vscodeExtPublisher = "pablodegroot";
          vscodeExtName = "glsl-intellisense";
          vscodeExtUniqueId = "pablodegroot.glsl-intellisense";
          src = pkgs.fetchurl {
            url = "https://open-vsx.org/api/pablodegroot/glsl-intellisense/0.4.0/file/pablodegroot.glsl-intellisense-0.4.0.vsix";
            hash = "sha256-tjln0r/gdkWYCIz11QGWHPi6d+I1GRB5fMu6rHG2wBc=";
          };
        })
        rust-lang.rust-analyzer
        golang.go
        ms-python.python
        detachhead.basedpyright
        charliermarsh.ruff
        llvm-vs-code-extensions.vscode-clangd
        mads-hartmann.bash-ide-vscode
      ];
      userSettings = {
        "git.confirmSync" = false;
        "explorer.confirmDelete" = false;
        "explorer.confirmDragAndDrop" = false;
        "editor.fontFamily" = "'Maple Mono NF CN', monospace";
        "git.autofetch" = true;
        "git.enableSmartCommit" = true;
        "haskell.plugin.semanticTokens.globalOn" = true;
        # One set of language defaults; project config files own detailed style rules.
        "[nix]" = {
          "editor.tabSize" = 2;
          "editor.insertSpaces" = true;
          "editor.formatOnSave" = true;
        };
        "[rust]" = {
          "editor.tabSize" = 4;
          "editor.insertSpaces" = true;
          "editor.formatOnSave" = true;
        };
        "[go]" = {
          "editor.tabSize" = 4;
          "editor.insertSpaces" = false;
          "editor.formatOnSave" = true;
        };
        "[python]" = {
          "editor.tabSize" = 4;
          "editor.insertSpaces" = true;
          "editor.formatOnSave" = true;
          "editor.defaultFormatter" = "charliermarsh.ruff";
        };
        "[c]" = {
          "editor.tabSize" = 4;
          "editor.insertSpaces" = true;
          "editor.formatOnSave" = true;
          "editor.defaultFormatter" = "llvm-vs-code-extensions.vscode-clangd";
        };
        "[cpp]" = {
          "editor.tabSize" = 4;
          "editor.insertSpaces" = true;
          "editor.formatOnSave" = true;
          "editor.defaultFormatter" = "llvm-vs-code-extensions.vscode-clangd";
        };
        "[typst]" = {
          "editor.tabSize" = 2;
          "editor.insertSpaces" = true;
          "editor.formatOnSave" = true;
        };
        "[haskell]" = {
          "editor.tabSize" = 2;
          "editor.insertSpaces" = true;
          "editor.formatOnSave" = true;
        };
        "[shellscript]" = {
          "editor.tabSize" = 2;
          "editor.insertSpaces" = true;
        };
        "[yaml]" = {
          "editor.tabSize" = 2;
          "editor.insertSpaces" = true;
          "editor.formatOnSave" = true;
        };
        "[toml]" = {
          "editor.tabSize" = 2;
          "editor.insertSpaces" = true;
          "editor.formatOnSave" = true;
        };

        "nix.enableLanguageServer" = true;
        "nix.formatterPath" = lib.getExe pkgs.nixfmt;
        "nix.serverPath" = [
          (lib.getExe pkgs.nixd)
          "--semantic-tokens"
        ];
        "nix.serverSettings".nixd = languages.nixd;

        "files.associations" = {
          "*.cu" = "cpp";
          "*.cuh" = "cpp";
        };
        "C_Cpp.intelliSenseEngine" = "disabled";
        "fish-lsp.executablePath" = lib.getExe pkgs.fish-lsp;
        "xml.server.preferBinary" = true;
        "xml.server.binary.path" = lib.getExe pkgs.lemminx;
        "fortran.fortls.path" = lib.getExe pkgs.fortls;
        "fortran.linter.compilerPath" = lib.getExe' pkgs.gfortran "gfortran";
        "fortran.formatting.formatter" = "fprettify";
        "fortran.formatting.path" = lib.getExe pkgs.fprettify;
        "zig.path" = lib.getExe' pkgs.zig "zig";
        "zig.zls.path" = lib.getExe pkgs.zls;
        "julia.executablePath" = lib.getExe' pkgs.julia-bin "julia";
        "r.executablePath" = lib.getExe' languages.r "R";
        "r.consolePath" = lib.getExe' languages.r "R";
        "postgres-language-server.bin" = lib.getExe pkgs.postgres-language-server;
        "postgres-language-server.allowVersionChecks" = false;
        "[javascript][javascriptreact][typescript][typescriptreact][html][css][scss]" = {
          "editor.defaultFormatter" = "prettier.prettier-vscode";
        };

        "go.useLanguageServer" = true;
        "go.alternateTools".gopls = lib.getExe pkgs.gopls;
        "rust-analyzer.server.path" = lib.getExe pkgs.rust-analyzer;
        "clangd.path" = lib.getExe' pkgs.clang-tools "clangd";
        "ruff.path" = [ (lib.getExe pkgs.ruff) ];
        "ruff.importStrategy" = "fromEnvironment";
        "haskell.manageHLS" = "PATH";
        "haskell.formattingProvider" = "fourmolu";
        "bashIde.shellcheckPath" = lib.getExe pkgs.shellcheck;
        "yaml.format.enable" = true;
        "evenBetterToml.schema.enabled" = true;
        "editor.semanticHighlighting.enabled" = true;
      };
    };
  };
}
