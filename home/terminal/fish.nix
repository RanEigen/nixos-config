# Shell 插件与日常工具缩写；系统维护使用完整命令。
{ pkgs, ... }:
{
  programs.fish = {
    enable = true;
    functions = {
      mkcd = {
        description = "Create a directory and enter it";
        body = ''
          if test (count $argv) -ne 1
              echo "Usage: mkcd <directory>" >&2
              return 2
          end

          mkdir -p -- "$argv[1]"; and cd -- "$argv[1]"
        '';
      };
      gitroot = {
        description = "Change to the current Git repository root";
        body = ''
          set -l root (command git rev-parse --show-toplevel 2>/dev/null)
          or begin
              echo "gitroot: not inside a Git repository" >&2
              return 1
          end

          cd -- "$root"
        '';
      };
      pickdir = {
        description = "Find a directory interactively and enter it";
        body = ''
          set -l directory (command fd --type d --hidden --exclude .git . | command fzf)
          or return

          if test -n "$directory"
              cd -- "$directory"
          end
        '';
      };
    };
    plugins = [
      {
        name = "transient-fish";
        src = pkgs.fishPlugins.transient-fish;
      }
      {
        name = "done";
        src = pkgs.fishPlugins.done;
      }
      {
        name = "autopair";
        src = pkgs.fishPlugins.autopair;
      }
      {
        name = "sponge";
        src = pkgs.fishPlugins.sponge;
      }
      {
        name = "bang-bang";
        src = pkgs.fishPlugins.bang-bang;
      }
      {
        name = "fish-you-should-use";
        src = pkgs.fishPlugins.fish-you-should-use;
      }
      {
        name = "bass";
        src = pkgs.fishPlugins.bass;
      }
      {
        name = "forgit";
        src = pkgs.fishPlugins.forgit;
      }
      {
        name = "git-abbr";
        src = pkgs.fishPlugins.git-abbr;
      }
    ];
    interactiveShellInit = ''
      set fish_greeting ""
      # test 不输出字符串，不能用命令替换判断是否处于容器。
      if not test -e /run/.containerenv; and not set -q CONTAINER_ID
          if type -q fastfetch; and not set -q FASTFETCH_RUN_ONCE
              set -gx FASTFETCH_RUN_ONCE 1
              fastfetch
          end
          set -g __done_min_cmd_duration 10000
          set -g __done_notify_sound 0
      end
    '';
    # 手写缩写仅覆盖日常工具；Git 快捷入口交给保留的插件，不重复定义。
    shellAbbrs = {
      ".." = "cd ..";
      "..." = "cd ../..";
      v = "nvim";
      clip = "wl-copy";
    };
  };

  programs.bash.enable = true;
}
