{ pkgs, ... }:
let
  qqUrl = "https://qqdl.gtimg.cn/qqfile/QQNTV2/9.9.37/release/816b3c79/QQ_3.2.35_261103_amd64_01.deb";
  # 当前锁定包集仍使用已失效的 3.2.34 下载地址；单独同步 nixpkgs 的 QQ 源。
  qq = pkgs.qq.overrideAttrs {
    version = "3.2.35-2026-11-03";
    src = pkgs.fetchurl {
      url = qqUrl;
      hash = "sha256-feA4YjJ6u9FtonEwQTaYyVF3grJxlK/Fk7w6v5tV+aw=";
      nativeBuildInputs = [ pkgs.jq ];
      # 腾讯下载地址需要先通过官方接口获取签名 URL。
      netrcPhase = ''
        touch netrc
        signedUrl=$(
          curl -fsS --retry 3 --connect-timeout 15 --max-time 60 \
            -X POST "https://im.qq.com/http2rpc/gotrpc/noauth/trpc.qqntv2.urlsign.UrlSign/GetSign" \
            -H "Content-Type: application/json" \
            -H 'x-oidb: {"uint32_command":"0x9b8e","uint32_service_type":1}' \
            --data ${
              pkgs.lib.escapeShellArg (builtins.toJSON { url = qqUrl; })
            } | jq -er '.data.url | select(type == "string" and length > 0)'
        )
        urls=("$signedUrl")
      '';
    };
  };
in
{
  home.packages = [ qq ];
  xdg.configFile."qq-flags.conf" = {
    text = ''
      --ozone-platform=wayland
    '';
  };
}
