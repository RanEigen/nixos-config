# 字体渲染、GTK / Qt、图标与光标。
{ pkgs, userConfig, ... }:
let
  catppuccinGtk = pkgs.catppuccin-gtk.override {
    accents = [ userConfig.preferences.catppuccin.accent ];
    variant = userConfig.preferences.catppuccin.flavor;
  };
in
{
  xdg.configFile = {
    "fontconfig/fonts.conf" = {
      source = ../assets/fonts.conf;
    };
    # libadwaita 不读取 gtk-theme-name，通过 CSS 注入主题。
    "gtk-4.0/gtk.css".source =
      "${catppuccinGtk}/share/themes/${userConfig.preferences.catppuccin.names.gtk}/gtk-4.0/gtk.css";
    "gtk-4.0/gtk-dark.css".source =
      "${catppuccinGtk}/share/themes/${userConfig.preferences.catppuccin.names.gtk}/gtk-4.0/gtk-dark.css";
    "gtk-4.0/assets" = {
      source = "${catppuccinGtk}/share/themes/${userConfig.preferences.catppuccin.names.gtk}/gtk-4.0/assets";
      recursive = true;
    };
  };
  gtk = {
    enable = true;
    gtk4.theme = null;
    theme = {
      name = userConfig.preferences.catppuccin.names.gtk;
      package = catppuccinGtk;
    };
    iconTheme = {
      name = userConfig.preferences.desktop.iconTheme;
      package = pkgs.papirus-icon-theme;
    };
    # GTK3/4 不写 im-module；GTK2 仅用于 X11。
    gtk2.extraConfig = "gtk-im-module=\"fcitx\"";
  };
  qt = {
    enable = true;
    platformTheme.name = "gtk3";
    style.name = "adwaita-dark";
  };
  home.pointerCursor = {
    enable = true;
    gtk.enable = true;
    x11.enable = true;
    size = userConfig.preferences.desktop.cursorSize;
  };

  catppuccin = {
    enable = true;
    autoEnable = true;
    inherit (userConfig.preferences.catppuccin) flavor accent;
    cursors.enable = true; # 光标端口不随 autoEnable。
    gtk.icon.enable = false; # 使用原版 Papirus-Dark。
    nvim.enable = false; # 由 Nixvim 配色模块管理。
    firefox.enable = false; # 浏览器仅包安装，没有 HM profile。
    kvantum.enable = false; # Qt 使用 GTK 平台主题。
  };
}
