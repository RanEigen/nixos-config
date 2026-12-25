# Fcitx5 / Rime 用户配置；系统接线见 system/input-method.nix。
{
  config,
  lib,
  pkgs,
  userConfig,
  ...
}:

let
  wanxiangGrammar = pkgs.fetchurl {
    name = "wanxiang-lts-zh-hans.gram";
    # Asset IDs pin content; the LTS tag itself is mutable. Updated by the root script.
    url = "https://api.github.com/repos/amzxyz/rime-wanxiang-data/releases/assets/920606382";
    curlOptsList = [
      "-H"
      "Accept: application/octet-stream"
    ];
    hash = "sha256-9SQpnjQneIPzYGjsLNA2uskdFmVsOfZieckUCKoKdCs=";
  };
  # OpenCC 1.4 requires an explicit group policy; upstream Emoji JSON omits it.
  # Preserve its existing short-circuit behavior. Remove when upstream supplies the field.
  emojiOpenCC = pkgs.runCommand "rime-emoji-opencc.json" { nativeBuildInputs = [ pkgs.jq ]; } ''
    jq --arg root "${pkgs.rime-ice}/share/rime-data/opencc/" '
      walk(if type == "object" then
        (if .type? == "group" then .match_policy //= "short_circuit" else . end)
        | (if .file? and (.file | startswith("/") | not) then
            .file = $root + .file else . end)
      else . end)' \
      ${pkgs.rime-ice}/share/rime-data/opencc/emoji.json > "$out"
  '';
in
{
  # 仅修复已有同步副本的可写性；不碰受 HM 管理的源文件、符号链接或用户词库。
  home.activation.prepareRimeSync = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${pkgs.coreutils}/bin/env PATH=${
      lib.makeBinPath [
        pkgs.coreutils
        pkgs.findutils
      ]
    } \
      ${pkgs.bash}/bin/bash ${../../scripts/prepare-rime-sync.sh} \
      ${lib.escapeShellArg "${config.xdg.dataHome}/fcitx5/rime/sync"}
  '';
  xdg = {
    configFile = {
      # 用户配置优先于 /etc/xdg，必须显式引用同一主题名。
      # 此文件归 HM 管理，GUI 改动应回写本模块；主题插件仍由系统模块安装。
      "fcitx5/conf/classicui.conf" = {
        text = ''
          Vertical Candidate List=False
          Font="Noto Sans CJK SC 11"
          MenuFont="Noto Sans CJK SC 10"
          Theme=${userConfig.preferences.catppuccin.names.fcitx5}
          DarkTheme=${userConfig.preferences.catppuccin.names.fcitx5}
          UseDarkTheme=True
          PerScreenDPI=True
        '';
      };

      "fcitx5/profile".text = ''
        [Groups/0]
        Name=Default
        Default Layout=us
        DefaultIM=rime

        [Groups/0/Items/0]
        Name=rime
        Layout=

        [GroupOrder]
        0=Default
      '';

      # 4. 输入法全局快捷键（Ctrl+Space 切换；Super+Space 让给启动器 Noctalia Launcher）
      "fcitx5/config" = {
        text = ''
          [Hotkey]
          # 按住切换键的修饰键时进行轮换切换
          EnumerateWithTriggerKeys=True
          # 向前切换输入法
          EnumerateForwardKeys=
          # 向后切换输入法
          EnumerateBackwardKeys=
          # 仅有 Default 分组，不复用中英切换键，也不占用启动器的 Super+Space。
          EnumerateGroupForwardKeys=
          EnumerateGroupBackwardKeys=
          # 轮换输入法时跳过第一个输入法
          EnumerateSkipFirst=False
          # 触发修饰键快捷键的时限 (毫秒)
          ModifierOnlyKeyTimeout=250

          [Hotkey/TriggerKeys]
          # Fcitx 使用 Control；Ctrl 会静默解析为空键。
          0=Control+space
          1=Shift+space
          2=Zenkaku_Hankaku
          3=Hangul

          [Hotkey/ActivateKeys]
          0=Hangul_Hanja

          [Hotkey/DeactivateKeys]
          0=Hangul_Romaja

          [Hotkey/AltTriggerKeys]
          0=Shift_L

          [Hotkey/PrevPage]
          0=Up

          [Hotkey/NextPage]
          0=Down

          [Hotkey/PrevCandidate]
          0=Shift+Tab

          [Hotkey/NextCandidate]
          0=Tab

          [Hotkey/TogglePreedit]
          0=Control+Alt+P

          [Behavior]
          # 默认激活：打开即中文；需要输命令时按 Ctrl+Space 切回英文
          ActiveByDefault=True
          # 重新聚焦时重置状态
          resetStateWhenFocusIn=No
          # 共享输入状态
          ShareInputState=No
          # 在程序中显示预编辑文本
          PreeditEnabledByDefault=True
          # 切换输入法时显示输入法信息
          ShowInputMethodInformation=True
          # 在焦点更改时显示输入法信息
          showInputMethodInformationWhenFocusIn=False
          # 显示紧凑的输入法信息
          CompactInputMethodInformation=True
          # 显示第一个输入法的信息
          ShowFirstInputMethodInformation=True
          # 默认页大小
          DefaultPageSize=5
          # 覆盖 XKB 选项
          OverrideXkbOption=False
          # 自定义 XKB 选项
          CustomXkbOption=
          # Force Enabled Addons
          EnabledAddons=
          # Force Disabled Addons
          DisabledAddons=
          # Preload input method to be used by default
          PreloadInputMethod=True
          # 允许在密码框中使用输入法
          AllowInputMethodForPassword=False
          # 输入密码时显示预编辑文本
          ShowPreeditForPassword=False
          # 保存用户数据的时间间隔（以分钟为单位）
          AutoSavePeriod=30

        '';
      };
    };
    dataFile = {
      "fcitx5/rime/wanxiang-lts-zh-hans.gram".source = wanxiangGrammar;
      "fcitx5/rime/opencc/emoji.json".source = emojiOpenCC;
      "fcitx5/rime/rime_ice.extended.dict.yaml".source = ./rime/rime_ice.extended.dict.yaml;
      "fcitx5/rime/nixos_math.dict.yaml".source = ./rime/nixos_math.dict.yaml;
      "fcitx5/rime/nixos_computer.dict.yaml".source = ./rime/nixos_computer.dict.yaml;

      # 5. 雾凇拼音：启用 rime_ice；定制全部收在 patch 下（rime 只读 patch 键）
      "fcitx5/rime/default.custom.yaml".text = ''
        patch:
          "schema_list":
            - schema: rime_ice
            - schema: double_pinyin_flypy

      '';

      # 雾凇官方提供的万象语法模型配方：增强上下文词语搭配预测。
      "fcitx5/rime/rime_ice.custom.yaml".text = ''
        patch:
          # translator 必须补丁到方案本身；default 不会自动继承这些字段。
          "translator/enable_user_dict": true
          "translator/dictionary": rime_ice.extended
          "translator/user_dict": rime_ice
          grammar:
            language: wanxiang-lts-zh-hans
            collocation_max_length: 6
            collocation_min_length: 3
            collocation_penalty: -14
            non_collocation_penalty: -6
            weak_collocation_penalty: -100
            rear_penalty: -20
          "translator/contextual_suggestions": false
          "translator/max_homophones": 8
      '';

      # 可选试用小鹤双拼；默认仍为全拼，且共用扩展词库、万象和原用户词典。
      "fcitx5/rime/double_pinyin_flypy.custom.yaml".text = ''
        patch:
          "translator/dictionary": rime_ice.extended
          "translator/user_dict": rime_ice
          "translator/enable_user_dict": true
          "translator/contextual_suggestions": false
          "translator/max_homophones": 8
          grammar:
            language: wanxiang-lts-zh-hans
            collocation_max_length: 6
            collocation_min_length: 3
            collocation_penalty: -14
            non_collocation_penalty: -6
            weak_collocation_penalty: -100
            rear_penalty: -20
      '';

    };
  };
}
