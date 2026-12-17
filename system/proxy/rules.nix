# 只下载需要的 MRS，不引入另一套 Nixpkgs 或整个规则仓库。
{ pkgs, lib }:
let
  revision = "87817e7477e76c6f6ce55a6ea29c44ac0279fc1c";
  hashes = {
    private = "sha256-30Uqsb+1cvNm8AAB+kUl8W8TfcZwrtLGCvAQDcOX0+w=";
    cn = "sha256-C4x8TZdzRxmR3WVzf9sW878bryUSyLdk1MI1MY8Bt8Y=";
    github = "sha256-oVvSzdhNsuvNyhrjBBJl+QFyRF69bAem6zEY5ZKeX6w=";
    openai = "sha256-B9ChxmgZh7yw20sx4zK717cgGZW5JQ2+KtxGVvJmX4c=";
    anthropic = "sha256-/SN5ebLuMTLOIAP9ypMx4qvNv+1S0ea76/4GQyGC/8Y=";
    google-gemini = "sha256-11JVPwieRW+aiKc8HorsJ+bj/cRBG9hfJkKjDVJ2qMw=";
    youtube = "sha256-4hKyzp85sw9OKrV9qe0JN2c2BrxWu0bl1VrX3ZrwCu8=";
    netflix = "sha256-2uzqBgtnrxyC/pYk56Fk9Z0Wvm7k1hJXUm4L4OmltXw=";
    spotify = "sha256-oTSFo0a/St1/jThZRTsRyaA/NOG/BHyZHxPb5Xwqfj8=";
    category-games = "sha256-zkTJ9cfYTbWQOe4DJaKemkvm963sFaLBU0xBjBWXQes=";
    "steam@cn" = "sha256-/YjdCRF43rKIGx87410L0NDpLZEhBOmJuLNI6dYH6Nk=";
    cn-ip = "sha256-/UM2OPpS9Qpo+qkeKJmJn1HALPMbswCkcg6XbihzFH0=";
  };
  baseUrl = "https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/${revision}";
in
pkgs.linkFarm "mihomo-rules" (
  lib.mapAttrs' (
    name: hash:
    let
      path = if name == "cn-ip" then "geo/geoip/cn.mrs" else "geo/geosite/${name}.mrs";
    in
    lib.nameValuePair "${name}.mrs" (
      pkgs.fetchurl {
        url = "${baseUrl}/${path}";
        name = "${name}.mrs";
        inherit hash;
      }
    )
  ) hashes
)
