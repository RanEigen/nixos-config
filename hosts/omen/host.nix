# Facts and runtime paths for this NixOS installation.
{ userConfig }:
{
  hostName = "omen";
  system = "x86_64-linux";
  hostId = "007f0200";
  nixosStateVersion = "25.05";

  # 可迁移的本机运行时路径只在此定义；应用内相对文件名仍由各自模块管理。
  paths = {
    configurationRepository = "${userConfig.user.homeDirectory}/nixos-config";
    nixAccessTokensFile = "/run/nix-access-tokens";
    sopsAgeKeyFile = "/var/lib/sops-nix/keys.txt";
  };

  proxy = rec {
    controllerHost = "127.0.0.1";
    controllerPort = 9090;
    controllerEndpoint = "${controllerHost}:${toString controllerPort}";
    dashboardUrl = "http://${controllerEndpoint}/ui/";
    subStorePort = 3001;
  };
}
