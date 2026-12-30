{
  inputs,
  userConfig,
  hostConfig,
  ...
}:
{
  environment.variables.NIXPKGS_ALLOW_UNFREE = "1";
  imports = [
    inputs.home-manager.nixosModules.home-manager
    ./networking.nix
    ./users.nix
    ./nix.nix
    ./packages.nix
    ./secrets.nix
  ];

  # 初次安装值，不随发行版升级。
  system.stateVersion = hostConfig.nixosStateVersion;
  nixpkgs.config = userConfig.nix.nixpkgsConfig;

  i18n = {
    defaultLocale = userConfig.preferences.locale.defaultLocale;
    supportedLocales = userConfig.preferences.locale.supportedLocales;
  };
  time.timeZone = userConfig.preferences.locale.timeZone;
  time.hardwareClockInLocalTime = false;
  services.timesyncd.servers = [
    "ntp.ntsc.ac.cn"
    "cn.ntp.org.cn"
    "ntp.sjtu.edu.cn"
  ];

  # 保留跨重启的故障日志，同时限制日志和崩溃转储的磁盘占用。
  services.journald.settings.Journal = {
    Storage = "persistent";
    SystemMaxUse = "1G";
    SystemKeepFree = "5G";
    MaxRetentionSec = "14day";
  };
  systemd.coredump.settings.Coredump = {
    MaxUse = "2G";
    KeepFree = "5G";
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-bak";
    # 避免启动期 D-Bus 竞态。
    startAsUserService = true;
    extraSpecialArgs = { inherit inputs userConfig hostConfig; };
    users.${userConfig.user.userName}.imports = [ ../home/base.nix ];
  };
  systemd.user.services.home-manager.wantedBy = [ "default.target" ];
}
