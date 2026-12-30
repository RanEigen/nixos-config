# 本机 EFI/Limine、Nixpkgs 最新稳定内核及双系统入口。
{
  config,
  pkgs,
  lib,
  ...
}:
{
  assertions = [
    {
      assertion = config.networking.hostName == "omen";
      message = "本引导配置包含 OMEN 专属 Limine、Windows 启动项及内核参数；请移除此模块并配置目标机。";
    }
  ];
  catppuccin.limine.enable = true;

  boot = {
    # 跟随锁定 Nixpkgs 的最新稳定内核，不采用 RC；更新 lock 后随系统构建。
    kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
    tmp = {
      useZram = true;
      cleanOnBoot = true;
      zramSettings = {
        zram-size = "ram * 1.0";
        compression-algorithm = "zstd";
        fs-type = "ext4";
      };
    };
    loader = {
      timeout = null;
      efi.canTouchEfiVariables = true;
      limine = {
        enable = true;
        efiSupport = true;
        efiInstallAsRemovable = true;
        maxGenerations = 5; # 保留回滚入口；部署前确认 ESP 剩余空间。
        enableEditor = true;
        extraConfig = ''
          mouse: yes
        '';
        resolution = "1920x1200x32";
        # 颜色由 catppuccin.limine 提供，避免覆盖其主题。
        style = {
          interface = {
            resolution = "auto";
            branding = "◆ Omen 16";
            helpHidden = true;
          };
          graphicalTerminal = {
            font = {
              scale = "2x2";
              spacing = 2;
            };
            margin = 180;
            marginGradient = 75;
          };
        };
        extraEntries = ''
          /Windows 11
            protocol: efi_boot_entry
            entry: Windows Boot Manager
        '';
      };
    };
    kernelParams = [
      "ibt=off"
      "nvidia-drm.modeset=1"
      "quiet"
      "splash"
      "boot.shell_on_fail"
      "loglevel=3"
      "rd.systemd.show_status=false"
      "vt.global_cursor_default=0"
    ];
  };
}
