# 合成器核心；键位与规则为同层纯数据文件。
{
  config,
  userConfig,
  ...
}:

let
  palette = userConfig.preferences.catppuccin.palette;
  binds = import ./umbriel-binds.nix;
  rules = import ./umbriel-rules.nix;

  core = {
    # 主机可提供输出配置；缺失时使用自动布局。
    include.optional.files = [ "machine.toml" ];

    general = {
      # environment 由合成器同步至 systemd user manager。
      # Noctalia/wlsunset 由用户服务启动；Fcitx 由系统模块的 XDG autostart 启动。
      # 不能再启动第二个 Fcitx，否则会争抢 D-Bus 名称。
      autostart = [ ];
      show_cheatsheet = true;
    };

    # 合成器作用域环境；系统会话作用域见 system/input-method.nix。
    # 合成器和登录会话都需要输入法变量
    environment = {
      LANGUAGE = userConfig.preferences.locale.language;
      LANG = userConfig.preferences.locale.defaultLocale;
      LC_CTYPE = userConfig.preferences.locale.ctypeLocale; # 漏字修复（副作用：steam 等 X11 应用可能无法用中文输入法）
      XMODIFIERS = "@im=fcitx";
      QT_IM_MODULES = "wayland;fcitx"; # Qt6 原生 text-input-v3 优先，fcitx 兜底
      QT_IM_MODULE = "fcitx";
      QT_QPA_PLATFORMTHEME = "gtk3";
      QT_QPA_PLATFORMTHEME_QT6 = "gtk3";
      QS_ICON_THEME = config.gtk.iconTheme.name; # 与 GTK 图标同源
      EDITOR = "vim";
    };

    input = {
      keyboard = {
        # 不写 layout/variant = 从系统 XKB 取（localectl 管理）
        repeat_rate = 35;
        repeat_delay = 250;
      };
      touchpad = {
        tap = true;
        natural_scroll = true;
      };
      mouse = {
        sensitivity = -0.15; # 轻微降速
        accel_profile = "flat"; # 禁用鼠标加速
      };
      cursor = {
        # 单一来源 = home.pointerCursor（home/theme.nix）
        theme = config.home.pointerCursor.name;
        size = config.home.pointerCursor.size;
        hide_timeout_ms = 15000; # 闲置 15s 自动隐藏
      };
    };

    layout = {
      gap = 12;
      extent_presets = [
        0.33333
        0.5
        0.66667
      ];
      scrolling.default_extent_fraction = 0.5;
      scrolling.center_focused = "never";
    };

    appearance = {
      prefer_no_csd = true;
      border_width = 3; # 焦点边框宽度
      corner_radius = 12;
      blur = {
        enabled = true;
        passes = 2; # 省 GPU（默认 3）
        radius = 5;
        noise = 0.02;
        saturation = 1.4;
      };
      shadow = {
        enabled = true;
        softness = 20;
        offset_x = -4;
        offset_y = -4;
      };
    };

    # 固定主题色；桌面壳另行使用壁纸取色。
    colors = {
      background = palette.surface2; # umbriel 面板兜底色
      backdrop = palette.surface2;
      inherit (palette) shadow;
      border = {
        focused = palette.mauve;
        unfocused = palette.surface2;
        outer = palette.overlay1;
      };
    };

    overview = {
      zoom = 0.5;
    };

    # 动画：spring:<damping>,<stiffness>
    animation = {
      workspaces.curve = "spring:0.82,400";
      windows_in = {
        curve = "spring:1.0,1000";
        style = "popin";
      };
      windows_out = {
        curve = "spring:0.8,400";
        style = "popin";
      };
      windows_move.curve = "spring:1.0,800";
      overview.curve = "spring:1.0,900";
    };
  };
in
{
  programs.umbriel = {
    enable = true;
    # NixOS 模块安装会话包，HM 只生成配置。
    package = null;
    settings = core // binds // rules;
  };
}
