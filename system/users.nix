# 用户、登录 shell 与 sops 密码接线。
{
  config,
  lib,
  pkgs,
  userConfig,
  ...
}:
{
  users = {
    users.${userConfig.user.userName} = {
      isNormalUser = true;
      shell = pkgs.fish;
      extraGroups = [
        "wheel"
        "input"
      ]
      ++ lib.optional config.networking.networkmanager.enable "networkmanager";
      # 密码必须在创建用户前解密。
      hashedPasswordFile = config.sops.secrets.user-password.path;
    };
    users.root.hashedPasswordFile = config.sops.secrets.root-password.path;
    mutableUsers = false;
  };
  programs.fish.enable = true;
  # 通用用户进程文件句柄软限制，不属于某台机器的 CPU/功耗调优。
  security.pam.loginLimits = [
    {
      domain = "*";
      type = "soft";
      item = "nofile";
      value = "65536";
    }
  ];
}
