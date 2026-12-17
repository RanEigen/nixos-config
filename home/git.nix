{ pkgs, userConfig, ... }:
{
  programs = {
    git = {
      enable = true;
      settings = {
        user = {
          name = userConfig.user.gitUserName;
          email = userConfig.user.gitEmail;
        };
        init.defaultBranch = "main";
      };
    };
    gh = {
      enable = true;
      settings.git_protocol = "ssh";
      extensions = with pkgs; [
        gh-pr-review
        gh-poi
      ];
    };
    gh-dash = {
      enable = true;
    };
    lazygit = {
      enable = true;
      # 直接使用 lazygit；不注册改变目录的 Fish 包装函数。
      enableFishIntegration = false;
    };
    delta = {
      enable = true;
      enableGitIntegration = true;
      options = {
        navigate = true;
        line-numbers = true;
        side-by-side = true;
      };
    };
  };
}
