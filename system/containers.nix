{ pkgs, userConfig, ... }:
let
  documentation = import ../lib/documentation.nix { inherit pkgs; };
in
{
  environment.systemPackages = [ pkgs.fuse-overlayfs ];
  programs.fuse.userAllowOther = true;
  users.users.${userConfig.user.userName}.extraGroups = [ "podman" ];
  home-manager.users.${userConfig.user.userName}.home.packages = [
    pkgs.distrobox
    (documentation.man pkgs.distrobox {
      "share/man/man1/distrobox-compatibility.1.gz" = [
        "distrobox-compatibility"
        "Distrobox image compatibility"
      ];
    })
  ];

  # Podman 为 distrobox 提供 rootless 容器。
  # 不开 dockerSocket：rootful 兼容 socket（/run/podman/podman.sock）≈ root；distrobox 用 rootless 即可
  virtualisation.podman.enable = true;

  virtualisation.containers = {
    enable = true;
    containersConf.settings = {
      engine = {
        env = [ "CONTAINERS_REGISTRIES_CONF=/etc/containers/registries.conf" ];
      };
    };
    registries.settings = {
      registry = [
        {
          location = "docker.io";
          # 配置国内可用的 mirror
          mirror = [
            { location = "docker.1ms.run"; }
            { location = "docker.xuanyuan.me"; }
            { location = "hub.rat.dev"; }
          ];
        }
      ];
    };
  };
}
