# Nix 客户端与 Store 维护。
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
  imports = [
    inputs.nix-index-database.nixosModules.nix-index
  ];
  # 系统管理与排障工具；打包和部署工具由用户开发环境提供。
  environment.systemPackages = with pkgs; [
    nix-du
    nix-tree
    dix
    npc
    nix-output-monitor
    nix-health
    nvd
    cachix
    angrr
    optnix
    manix
    nix-search-tv
    fh
  ];

  nix = {
    # Track the newest Nix release available in the locked nixpkgs revision.
    package = pkgs.nixVersions.latest;
    registry.nixpkgs.flake = inputs.nixpkgs;
    settings = {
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
      warn-dirty = false;
      # Keep build parallelism below the 32-thread CPU capacity to leave
      # memory headroom on the 24 GiB Omen.
      max-jobs = 4;
      cores = 6;
      builders-use-substitutes = true;
      log-lines = 50;
    };
    extraOptions = ''
      include ${hostConfig.paths.nixAccessTokensFile}
    '';
    # sops include 仅在激活后存在；缺失时由 secrets.nix 预置空文件。
    checkAllErrors = false;
    # 自动清理使用 nh 的代际/时间保留策略；手动清理须显式选择保留参数。
    gc.automatic = false;
    optimise.automatic = true;
  };

  systemd.services.nix-daemon.environment.GOPROXY = goProxy;
  environment.sessionVariables.GOPROXY = goProxy;
  programs = {
    nh = {
      enable = true;
      flake = hostConfig.paths.configurationRepository;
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
