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
  # Zen 与 CachyOS 作为可选启动项。
  specialisation.zen.configuration.boot.kernelPackages = pkgs.linuxPackages_zen;
  specialisation.cachyos.configuration.boot.kernelPackages = pkgs.linuxPackages_cachyos;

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
        maxGenerations = 3; # ESP 容量限制；保留回滚入口。
        # 上游额外生成一个直达项；只保留完整代际菜单，不删回滚或特殊化。
        extraInstallCommands = ''
          ${pkgs.gnused}/bin/sed -i \
            '/^\/NixOS$/,/^\/+NixOS generations$/{ /^\/+NixOS generations$/!d; }' \
            ${lib.escapeShellArg "${config.boot.loader.efi.efiSysMountPoint}/limine/limine.conf"}
        '';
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
