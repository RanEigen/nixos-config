# 主机按需启用镜像选择、缓存信任和下载策略。
{ inputs, ... }:
{
  imports = [ inputs.selector4nix.nixosModules.selector4nix ];
  nix.settings = {
    # 第三方独有的构建产物由 Nix 直接查询，避免镜像的 404 影响命中。
    extra-substituters = [
      "https://nyx-cache.chaotic.cx/"
      "https://noctalia.cachix.org/"
      "https://catppuccin.cachix.org/"
    ];
    trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      "catppuccin.cachix.org-1:noG/4HkbhJb+lUAdKrph6LaozJvAeEEZj4N732IysmU="
    ];
    http2 = true;
    # Avoid aborting cache/archive requests on transient slow connections.
    connect-timeout = 15;
    stalled-download-timeout = 240;
    filetransfer-retry-attempts = 5;
    # High network concurrency for cache lookups and downloads. This can
    # improve throughput, but increases pressure on caches and the daemon.
    http-connections = 64;
    max-substitution-jobs = 32;
  };

  services.selector4nix = {
    enable = true;
    # 主缓存通过 selector4nix 在官方源及其镜像之间选择。
    configureSubstituter = "overwrite";
    enablePersistentCaching = true;
    settings = {
      network = {
        # Race cache metadata lookups aggressively; allow large NAR transfers
        # enough time to finish on slower mirrors.
        nar_info_timeout_secs = 12;
        nar_timeout_secs = 180;
        max_concurrent_requests = 32;
        tolerance_msecs = 25;
        # Parallel range requests improve throughput for large NARs.
        chunked_streaming = true;
        max_retries = 5;
      };
      proxy.resolution_policy = "preference";
      cache_info.priority = 30;
      cache = {
        nar_info_cache_capacity = 16384;
        nar_info_ttl_secs = 21600;
        nar_file_cache_capacity = 16384;
        nar_file_ttl_secs = 21600;
      };
      # 国内镜像同权，官方源需快约 125 ms 才能抵消优先级差。
      substituters =
        map
          (host: {
            url = "https://${host}/nix-channels/store/";
            priority = 10;
          })
          [
            "mirror.nju.edu.cn"
            "mirror.sjtu.edu.cn"
            "mirrors.ustc.edu.cn"
            "mirrors.zju.edu.cn"
            "mirrors.tuna.tsinghua.edu.cn"
          ]
        ++ [
          {
            url = "https://cache.nixos.org/";
            priority = 15;
          }
        ];
    };
  };
}
