# 本仓库服务集成：Nixpkgs 尚无 Sub-Store 服务模块。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.sub-store;
  origin = "http://127.0.0.1:${toString cfg.port}";
in
{
  options.services.sub-store = {
    enable = lib.mkEnableOption "local Sub-Store subscription management";
    package = lib.mkPackageOption pkgs "sub-store" { };
    frontendPackage = lib.mkPackageOption pkgs "sub-store-frontend" { };
    port = lib.mkOption {
      type = lib.types.port;
      default = 3001;
      description = "Loopback-only combined frontend/backend port.";
    };
    environmentFile = lib.mkOption {
      type = lib.types.str;
      description = ''
        Runtime systemd EnvironmentFile containing only
        SUB_STORE_FRONTEND_BACKEND_PATH=/ followed by 64 lowercase hex digits.
        Use a sops template, never a Store file containing a real secret.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = lib.hasPrefix "/" cfg.environmentFile;
        message = "services.sub-store.environmentFile must be an absolute runtime path.";
      }
    ];
    systemd.services.sub-store = {
      description = "Local Sub-Store subscription manager";
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      environment = {
        SUB_STORE_BACKEND_API_HOST = "127.0.0.1";
        SUB_STORE_BACKEND_API_PORT = toString cfg.port;
        SUB_STORE_BACKEND_MERGE = "true";
        SUB_STORE_FRONTEND_PATH = toString cfg.frontendPackage;
        SUB_STORE_DATA_BASE_PATH = "/var/lib/sub-store";
        SUB_STORE_CORS_ALLOWED_ORIGINS = origin;
        # No implicit dependency on the local Mihomo proxy.
        HTTP_PROXY = "";
        HTTPS_PROXY = "";
        ALL_PROXY = "";
        http_proxy = "";
        https_proxy = "";
        all_proxy = "";
        NO_PROXY = "localhost,127.0.0.1,::1";
        no_proxy = "localhost,127.0.0.1,::1";
        NODE_EXTRA_CA_CERTS = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
      };
      script = ''
        # Fail closed instead of allowing "/" or an absent prefix.
        if [[ ! "''${SUB_STORE_FRONTEND_BACKEND_PATH:-}" =~ ^/[0-9a-f]{64}$ ]]; then
          exit 78
        fi
        exec ${lib.getExe cfg.package}
      '';
      serviceConfig = {
        DynamicUser = true;
        User = "sub-store";
        StateDirectory = "sub-store";
        StateDirectoryMode = "0700";
        WorkingDirectory = "/var/lib/sub-store";
        EnvironmentFile = cfg.environmentFile;
        UMask = "0077";
        Restart = "on-failure";
        RestartSec = "5s";
        RestartPreventExitStatus = [ 78 ];
        CapabilityBoundingSet = "";
        AmbientCapabilities = "";
        NoNewPrivileges = true;
        PrivateTmp = true;
        PrivateDevices = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectKernelLogs = true;
        ProtectControlGroups = true;
        ProtectClock = true;
        ProtectHostname = true;
        ProtectProc = "invisible";
        ProcSubset = "pid";
        RestrictSUIDSGID = true;
        RestrictNamespaces = true;
        RestrictRealtime = true;
        LockPersonality = true;
        RestrictAddressFamilies = [
          "AF_UNIX"
          "AF_INET"
          "AF_INET6"
        ];
        SystemCallArchitectures = "native";
        # V8 needs executable JIT memory: do not enable MemoryDenyWriteExecute.
        # Upstream prints its private prefix and subscription URLs. Do not send
        # application output to the ordinary journal; systemd still reports exits.
        StandardOutput = "null";
        StandardError = "null";
      };
    };
  };
}
