# 无专属配置的桌面应用与会话工具。
{ pkgs, ... }:
{
  home.packages = with pkgs; [
    # 浏览器与应用
    firefox
    google-chrome
    imv
    wpsoffice-cn

    wechat
    # 文档工具
    kdePackages.kimageformats
    kdePackages.okular
    # 会话工具
    wl-clipboard
    libnotify
    udiskie
    localsend
  ];
}
