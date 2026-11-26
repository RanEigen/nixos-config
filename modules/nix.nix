# Nix 客户端、缓存与 Store 维护。
{
  inputs,
  userConfig,
  hostConfig,
  pkgs,
  ...
}:
let
  goProxy = "https://goproxy.cn,direct";
in
{
  imports = [ inputs.nix-index-database.nixosModules.nix-index ];
  # Temporary Rust/system-library build fixes live in one removable overlay.
  nixpkgs.overlays = [
    inputs.self.overlays.default
    inputs.self.overlays.temporaryPackageBuildFixes
  ];
  # 保留完整的 Nix 管理、打包、排障与部署工具，不要求先进入 devShell。
  environment.systemPackages = with pkgs; [
    nix-update
    nix-du
    nix-tree
    dix
    nixdoc
    nix-init
    nix-prefetch
    nix-eval-jobs
    hydra-check
    npc
    nix-output-monitor
    flake-checker
    nix-melt
    nix-health
    nvd
    devenv
    cachix
    angrr
    optnix
    manix
    nix-search-tv
    nixos-anywhere
    fh
  ];

  nix = {
    # Track the newest Nix release available in the locked nixpkgs revision.
    package = pkgs.nixVersions.latest;
    registry.nixpkgs.flake = inputs.nixpkgs;
    settings = {
      # 上游缓存只在 selector4nix 配置中维护；官方公钥由 nixpkgs 默认提供。
      trusted-public-keys = [
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        "catppuccin.cachix.org-1:noG/4HkbhJb+lUAdKrph6LaozJvAeEEZj4N732IysmU="
      ];
      trusted-users = [
        "@wheel"
        userConfig.user.userName
      ];
      experimental-features = [
        "nix-command"
        "flakes"
        "pipe-operators"
        "auto-allocate-uids"
        "cgroups"
      ];
      # Store 去重交给定时 optimise，避免每次导入都扫描；GC 使用默认输出保留策略。
      min-free = "2G";
      max-free = "8G";
      http2 = true;
      # Avoid aborting cache/archive requests on transient slow connections.
      connect-timeout = 15;
      stalled-download-timeout = 240;
      filetransfer-retry-attempts = 5;
      # High network concurrency for cache lookups and downloads. This can
      # improve throughput, but increases pressure on caches and the daemon.
      http-connections = 64;
      max-substitution-jobs = 32;
      warn-dirty = false;
      # Balance parallel derivations with per-build CPU for the 24 GiB Omen.
      max-jobs = 3;
      cores = 6;
      builders-use-substitutes = true;
      log-lines = 50;
    };
    extraOptions = ''
      include ${hostConfig.nixAccessTokensFile}
    '';
    # sops include 仅在激活后存在；缺失时由 secrets.nix 预置空文件。
    checkAllErrors = false;
    # 自动清理使用 nh 的代际/时间保留策略；手动清理须显式选择保留参数。
    gc.automatic = false;
    optimise.automatic = true;
  };

  services.selector4nix = {
    enable = true;
    # Route all Nix cache lookups through selector4nix; upstream caches live in its config.
    configureSubstituter = "overwrite";
    logLevel = "info";
    enablePersistentCaching = true;
    settings = {
      network = {
        # Race cache metadata lookups aggressively; allow large NAR transfers
        # enough time to finish on slower mirrors.
        nar_info_timeout_secs = 12;
        nar_timeout_secs = 180;
        max_concurrent_requests = 32;
        tolerance_msecs = 25;
        ignore_nar_info_error = false;
        periodic_probing = true;
        # Parallel range requests improve throughput for large NARs.
        chunked_streaming = true;
        streaming_chunk_max_len = 4194304;
        streaming_window_max_len = 8;
        max_retries = 5;
      };
      proxy = {
        resolution_policy = "preference";
        rewrite_nar_url = true;
        rewrite_to_target = "self";
      };
      cache_info.priority = 30;
      cache = {
        nar_info_cache_capacity = 16384;
        nar_info_ttl_secs = 21600;
        nar_file_cache_capacity = 16384;
        nar_file_ttl_secs = 21600;
      };
      substituters = [
        {
          url = "https://mirror.sjtu.edu.cn/nix-channels/store/";
          priority = 10;
          max_concurrent_requests = 24;
          nar_info_timeout_secs = 10;
          nar_timeout_secs = 180;
        }
        {
          # Prefer the NJU mirror when it is responsive; TLS verification stays enabled.
          url = "https://mirror.nju.edu.cn/nix-channels/store/";
          priority = 5;
          max_concurrent_requests = 24;
          nar_info_timeout_secs = 10;
          nar_timeout_secs = 180;
        }
        {
          url = "https://cache.nixos.org/";
          priority = 40;
          max_concurrent_requests = 32;
          nar_info_timeout_secs = 12;
          nar_timeout_secs = 180;
        }
        {
          url = "https://nyx-cache.chaotic.cx/";
          priority = 40;
          max_concurrent_requests = 12;
          nar_info_timeout_secs = 15;
          nar_timeout_secs = 180;
        }
        {
          url = "https://noctalia.cachix.org/";
          priority = 40;
          max_concurrent_requests = 8;
          nar_info_timeout_secs = 12;
          nar_timeout_secs = 180;
        }
        {
          url = "https://catppuccin.cachix.org/";
          priority = 40;
          max_concurrent_requests = 8;
          nar_info_timeout_secs = 12;
          nar_timeout_secs = 180;
        }
      ];
    };
  };

  systemd.services.nix-daemon.environment.GOPROXY = goProxy;
  environment.sessionVariables.GOPROXY = goProxy;
  programs = {
    nh = {
      enable = true;
      flake = hostConfig.configurationRepository;
      clean = {
        enable = true;
        dates = "weekly";
        extraArgs = "--keep 15 --keep-since 14d";
      };
    };
    nix-index.enable = true;
    nix-index-database.comma.enable = true;
    command-not-found.enable = false;
  };
}
