# 无专属配置的桌面应用与会话工具。
{ pkgs, userConfig, ... }:
let
  documentation = import ../lib/documentation.nix { inherit pkgs; };
  # WPS 自带定制 Qt5，仅提供 X11 插件；隔离桌面的 Wayland 与字符集覆盖。
  wpsWithInputMethod = pkgs.symlinkJoin {
    name = "wpsoffice-cn-fcitx";
    paths = [ pkgs.wpsoffice-cn ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      for app in wps et wpp wpspdf; do
        wrapProgram "$out/bin/$app" \
          --unset LC_ALL \
          --set QT_QPA_PLATFORM xcb \
          --set GDK_BACKEND x11 \
          --set GTK_IM_MODULE fcitx \
          --set QT_QPA_PLATFORMTHEME "" \
          --set QT_QPA_PLATFORMTHEME_QT6 "" \
          --set QT_IM_MODULE fcitx \
          --set QT_IM_MODULES fcitx \
          --set XMODIFIERS @im=fcitx \
          --set LANG ${pkgs.lib.escapeShellArg userConfig.preferences.locale.defaultLocale} \
          --set LC_CTYPE ${pkgs.lib.escapeShellArg userConfig.preferences.locale.defaultLocale}
      done
    '';
  };
in
{
  home.packages = with pkgs; [
    # 浏览器与应用
    firefox
    google-chrome
    imv
    wpsWithInputMethod

    wechat
    # 文档工具
    kdePackages.kimageformats
    kdePackages.okular
    (documentation.man kdePackages.okular {
      "share/man/tr/man1/okular.1.gz" = [
        "okular"
        "document viewer"
      ];
    })
    # 会话工具
    wl-clipboard
    libnotify
    udiskie
    localsend
  ];
}
