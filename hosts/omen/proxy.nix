# 本机原生代理、订阅服务与运行时秘密接线。
{
  config,
  pkgs,
  userConfig,
  hostConfig,
  ...
}:
let
  yaml = pkgs.formats.yaml { };
  tuiPath = config.sops.templates.mihomo-tui.path;
in
{
  imports = [
    ../../system/proxy/mihomo.nix
    ../../system/proxy/sub-store.nix
  ];

  services = {
    mihomo = {
      # String, not a Nix path literal: never copy the private YAML into the Store.
      # Upstream LoadCredential reads it as root before applying service isolation.
      configFile = "${userConfig.user.homeDirectory}/.config/mihomo/manual.yaml";
      # 面板、TUI 与服务复用主机端点；私有 YAML 不再单独决定监听地址。
      extraOpts = "-ext-ctl ${hostConfig.proxy.controllerEndpoint}";
    };
    sub-store = {
      enable = true;
      port = hostConfig.proxy.subStorePort;
      environmentFile = config.sops.templates.sub-store-environment.path;
    };
  };
  sops = {
    secrets = {
      sub-store-path = {
        sopsFile = ../../secrets/proxy.yaml;
        key = "sub-store-path";
      };
      mihomo-api-secret = {
        sopsFile = ../../secrets/proxy.yaml;
        key = "mihomo-api-secret";
      };
    };
    templates = {
      sub-store-environment = {
        content = "SUB_STORE_FRONTEND_BACKEND_PATH=${config.sops.placeholder.sub-store-path}\n";
        mode = "0400";
        restartUnits = [ "sub-store.service" ];
      };
      mihomo-tui = {
        file = yaml.generate "mihomo-tui-template.yaml" {
          mihomo-api = "http://${hostConfig.proxy.controllerEndpoint}";
          mihomo-secret = config.sops.placeholder.mihomo-api-secret;
          runtime-config = false;
          ui = {
            language = "zh-CN";
            startup-tab = "Proxies";
          };
        };
        owner = userConfig.user.userName;
        mode = "0400";
      };
    };
  };
  home-manager.users.${userConfig.user.userName} = { config, ... }: {
    home.packages = [ pkgs.mihomo-tui ];
    xdg.configFile = {
      "mihomo-tui/config.yaml".source = config.lib.file.mkOutOfStoreSymlink tuiPath;
    };
  };
}
