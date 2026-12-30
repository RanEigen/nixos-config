# 系统会话与合成器均需设置 IM 变量。
{ pkgs, lib, ... }:
{
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5.addons = with pkgs; [
      # Rime 必须同时提供 schema 数据。
      (
        (fcitx5-rime.override {
          rimeDataPkgs = [
            # 雾凇与通用数据有同名双拼方案；必须优先雾凇，通用数据仅作补充。
            pkgs.rime-ice
            pkgs.rime-data
          ];
        }).overrideAttrs
          {
            # ECM 仅提供查找模块；通用 hook 的 KDE 安装目录不适用于本包。
            # 原生 CMake policy 下限替代旧兼容模式，不过滤或关闭任何警告。
            # 上游和 nixpkgs 修复 configure 接线后移除此 override。
            configurePhase = ''
              runHook preConfigure
              cmake -S . -B build \
                -DCMAKE_POLICY_VERSION_MINIMUM=3.10 \
                -DCMAKE_BUILD_TYPE=Release \
                -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF \
                -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF \
                -DCMAKE_INSTALL_PREFIX="$out" \
                -DCMAKE_INSTALL_LIBDIR=lib \
                -DRIME_DATA_DIR="$out/share/rime-data"
              cd build
              runHook postConfigure
            '';
          }
      )
      # Qt5/Qt6/GTK 前端由原生 fcitx5-with-addons 包提供，不重复列入。
      qt6Packages.fcitx5-chinese-addons
    ];
  };
  environment = {
    # fcitx5-diagnose 检查 XIM 注册及 XWayland 窗口激活需要 xprop。
    systemPackages = [ pkgs.xprop ];
    sessionVariables = {
      QT_IM_MODULES = "wayland;fcitx";
      QT_IM_MODULE = "fcitx";
      XMODIFIERS = "@im=fcitx";
      SDL_IM_MODULE = "fcitx";
      GLFW_IM_MODULE = "ibus"; # kitty 使用 fcitx5 的 ibus 兼容接口。
    };
    # GTK3/4 使用 text-input-v3，覆盖上游自动注入。
    variables.GTK_IM_MODULE = lib.mkForce "";
  };
}
