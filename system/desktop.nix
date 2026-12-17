# 登录、桌面会话、认证与 portal。
{
  inputs,
  userConfig,
  pkgs,
  ...
}:
{
  imports = [
    inputs.catppuccin.nixosModules.catppuccin
    inputs.noctalia.nixosModules.default
    inputs.noctalia-greeter.nixosModules.default
    inputs.umbriel.nixosModules.default
    ./input-method.nix
    ./theme.nix
  ];
  home-manager.users.${userConfig.user.userName}.imports = [ ../home/desktop ];

  # LocalSend 随桌面部署；基础配置不开放此端口。
  networking.firewall = {
    allowedTCPPorts = [ 53317 ];
    allowedUDPPorts = [ 53317 ];
  };
  programs = {
    umbriel.enable = true;
    noctalia.enable = true;
    dconf.enable = true;
    appimage = {
      enable = true;
      binfmt = true;
    };
    fuse.userAllowOther = true;
  };
  services = {
    displayManager.noctalia-greeter.enable = true;
    greetd.enable = true;
    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };
    udisks2.enable = true;
    gvfs.enable = true;
    fwupd.enable = true;
    gnome.gnome-keyring.enable = true;
  };
  security.polkit.enablePkexecWrapper = true;
  # 上游 helper 以固定 action 同步外观；无 logind 会话，不能要求 subject.active/local。
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.noctalia.greeter.sync-appearance"
          && subject.isInGroup("wheel")) {
        return polkit.Result.YES;
      }
    });
  '';
  systemd.services.greetd.unitConfig = {
    StartLimitIntervalSec = "300";
    StartLimitBurst = 30;
  };
  xdg.portal = {
    enable = true;
    extraPortals = [
      pkgs.xdg-desktop-portal-gnome
      inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
    config.common = {
      default = "*";
      "org.freedesktop.impl.portal.FileChooser" = [
        "luciole"
        "gnome"
      ];
    };
  };
  environment.systemPackages = with pkgs; [
    gsettings-desktop-schemas
    xwayland-satellite
    cups-pk-helper
    pulseaudio # pactl，用于 PipeWire 排障。
    alsa-utils
  ];
  fonts.packages = with pkgs; [
    maple-mono.NF-CN
    nerd-fonts.jetbrains-mono
    lxgw-neoxihei
    noto-fonts-cjk-sans
    noto-fonts
    noto-fonts-color-emoji
    inter
    fira-code
  ];
  environment.sessionVariables.GSETTINGS_SCHEMA_DIR = "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/gsettings-desktop-schemas-${pkgs.gsettings-desktop-schemas.version}/glib-2.0/schemas";
}
