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
  # Commands resolve in the worktree environment; no nested nix develop or global tool paths.
  task = label: command: args: {
    inherit label command args;
    cwd = "$ZED_WORKTREE_ROOT";
    save = "all";
    shell.program = "${pkgs.bash}/bin/bash";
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
    userTasks = [
      (
        (task "Haskell: run current file (standalone)" "runghc" [ "$ZED_FILE" ])
        // {
          cwd = "$ZED_DIRNAME";
        }
      )
      (
        (task "Haskell: GHCi current file (standalone)" "ghci" [ "$ZED_FILE" ])
        // {
          cwd = "$ZED_DIRNAME";
        }
      )
      (
        (task "Haskell: typecheck current file (standalone)" "ghc" [
          "-fno-code"
          "$ZED_FILE"
        ])
        // {
          cwd = "$ZED_DIRNAME";
        }
      )
      (task "Haskell: Cabal REPL" "cabal" [ "repl" ])
      (task "Haskell: Cabal test" "cabal" [ "test" ])
      (task "Haskell: Shakefile" "runghc" [ "Shakefile.hs" ])
      (task "Haskell: HLint" "hlint" [ "." ])
      (task "CMake: configure Debug (build/)" "cmake" [
        "-S"
        "."
        "-B"
        "build"
        "-G"
        "Ninja"
        "-DCMAKE_BUILD_TYPE=Debug"
        "-DCMAKE_EXPORT_COMPILE_COMMANDS=ON"
      ])
      (task "CMake: build (build/)" "cmake" [
        "--build"
        "build"
      ])
      (task "CMake: test (build/)" "ctest" [
        "--test-dir"
        "build"
        "--output-on-failure"
      ])
      (task "C/C++: clang-tidy current file (build/)" "clang-tidy" [
        "-p"
        "build"
        "$ZED_FILE"
      ])
      (task "Rust: Clippy" "cargo" [
        "clippy"
        "--all-targets"
      ])
      (task "Go: build" "go" [
        "build"
        "./..."
      ])
      (task "Go: lint" "golangci-lint" [ "run" ])
      (task "Python: test" "python" [
        "-m"
        "pytest"
      ])
      (task "Python: Ruff check" "ruff" [
        "check"
        "."
      ])
      (task "Typst: compile current document" "typst" [
        "compile"
        "$ZED_FILE"
      ])
      (task "Typst: live preview current document" "tinymist" [
        "preview"
        "--open"
        "$ZED_FILE"
      ])
      # Reuse the LaTeX extension's build tasks; only add manual PDF search.
      (task "LaTeX: preview current document (Okular)" "okular" [
        "--editor-cmd"
        "zeditor '%f':%l:%c"
        "$ZED_DIRNAME/$ZED_STEM.pdf#src:$ZED_ROW $ZED_FILE"
      ])
      (task "Nix: check (evaluation only)" "nix" [
        "flake"
        "check"
        "--no-build"
        "--no-write-lock-file"
        "--option"
        "abort-on-warn"
        "true"
      ])
      (task "Nix: statix" "statix" [ "check" ])
      (task "Nix: deadnix" "deadnix" [ "." ])
    ];
    userKeymaps = [
      {
        context = "Workspace";
        bindings = {
          ctrl-alt-t = "task::Spawn";
          ctrl-alt-r = [
            "task::Rerun"
            { reevaluate_context = true; }
          ];
        };
      }
    ];
    # Rust/Go/Python also supply contextual debug scenarios through Zed itself.
    userDebug = [
      {
        label = "Python: current file";
        adapter = "Debugpy";
        request = "launch";
        program = "$ZED_FILE";
        cwd = "$ZED_WORKTREE_ROOT";
      }
      {
        label = "Go: current package";
        adapter = "Delve";
        request = "launch";
        mode = "debug";
        program = "$ZED_DIRNAME";
        cwd = "$ZED_WORKTREE_ROOT";
      }
      {
        label = "Rust: Cargo build (GDB)";
        adapter = "GDB";
        build = {
          command = "cargo";
          args = [ "build" ];
          cwd = "$ZED_WORKTREE_ROOT";
        };
      }
      {
        label = "C: current standalone file (GDB)";
        adapter = "GDB";
        request = "launch";
        program = "$ZED_WORKTREE_ROOT/.zed-debug/$ZED_STEM";
        cwd = "$ZED_WORKTREE_ROOT";
        build = {
          command = ''mkdir -p "$ZED_WORKTREE_ROOT/.zed-debug" && cc -g -O0 "$ZED_FILE" -o "$ZED_WORKTREE_ROOT/.zed-debug/$ZED_STEM"'';
          shell.program = "${pkgs.bash}/bin/bash";
          save = "all";
        };
      }
      {
        label = "C++: current standalone file (GDB)";
        adapter = "GDB";
        request = "launch";
        program = "$ZED_WORKTREE_ROOT/.zed-debug/$ZED_STEM";
        cwd = "$ZED_WORKTREE_ROOT";
        build = {
          command = ''mkdir -p "$ZED_WORKTREE_ROOT/.zed-debug" && c++ -g -O0 "$ZED_FILE" -o "$ZED_WORKTREE_ROOT/.zed-debug/$ZED_STEM"'';
          shell.program = "${pkgs.bash}/bin/bash";
          save = "all";
        };
      }
    ];
    userSettings = {
      load_direnv = "shell_hook";
      # HLS inferred signatures use Code Lens, not inlay hints.
      # Zed 1.30 exposes this as an editor-wide setting only.
      code_lens = "on";
      # nix develop 的 SHELL 可能是不含交互功能的 Bash；不要拿它渲染 Starship。
      # 非登录 Fish 保留工作区环境，项目工具仍从 PATH 解析。
      terminal.shell.with_arguments = {
        program = lib.getExe pkgs.fish;
        args = [ "--interactive" ];
      };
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
        Fortran = {
          format_on_save = "on";
          language_servers = [ "fortls" ];
          formatter.external = {
            command = "fprettify";
            arguments = [ "-" ];
          };
        };
        Fish.formatter.external.command = "fish_indent";
        Nix = {
          tab_size = 2;
          hard_tabs = false;
          format_on_save = "on";
          formatter = {
            external = {
              command = "nixfmt";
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
        fortls.binary.path = null;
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
        texlab = {
          binary.path = null;
          # The extension detects the existing Okular and supplies SyncTeX search.
          settings.texlab.build = {
            onSave = false;
            forwardSearchAfter = false;
          };
        };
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
        rust-analyzer.binary.path = null;
        gopls.binary.path = null;
        basedpyright.binary = {
          path = null;
          arguments = [ "--stdio" ];
        };
        ruff.binary = {
          path = null;
          arguments = [ "server" ];
        };
        clangd.binary.path = null;
        tinymist = {
          binary.path = null;
          settings = {
            formatterMode = "typstyle";
            exportPdf = "onSave";
          };
        };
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
        # Keep system/HM completion globally without creating workspace files.
        nixd.settings = languages.nixd // {
          formatting.command = [ "nixfmt" ];
        };
      };
      # Zed 1.30 expects the debugpy adapter directory here, not a Python executable.
      # Only the adapter is global; python3 is resolved from the project PATH.
      dap.Debugpy.binary = "${pkgs.python3Packages.debugpy}/${pkgs.python3.sitePackages}/debugpy/adapter";
    };
  };
}
