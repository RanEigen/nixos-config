# 代理领域检查；flake/checks.nix 只负责与仓库其他检查组合。
{
  pkgs,
  lib,
  hostConfiguration,
  homeManagerUserConfiguration,
}:
{
  proxy-client =
    assert hostConfiguration.services.mihomo.enable;
    assert hostConfiguration.services.mihomo.tunMode;
    assert hostConfiguration.services.mihomo.webui == pkgs.metacubexd;
    assert
      toString hostConfiguration.services.mihomo.configFile
      == "${homeManagerUserConfiguration.home.homeDirectory}/.config/mihomo/manual.yaml";
    assert !(hostConfiguration.systemd.services ? proxy-policy-prepare);
    assert !(homeManagerUserConfiguration.home.sessionVariables ? fcproxy_port);
    assert hostConfiguration.systemd.services.mihomo.serviceConfig.Restart == "on-failure";
    assert hostConfiguration.systemd.services.mihomo.serviceConfig.DynamicUser;
    assert builtins.elem pkgs.mihomo-tui homeManagerUserConfiguration.home.packages;
    assert !(builtins.elem pkgs.mihomo-tui hostConfiguration.environment.systemPackages);
    pkgs.runCommand "proxy-client-check" { } ''
      # CLI 查询也可能初始化用户目录，不能读写构建者的真实 HOME。
      export HOME="$TMPDIR/home"
      export XDG_CONFIG_HOME="$HOME/.config"
      # 客户端即便使用 Unix socket 也会初始化 TLS 根证书。
      export SSL_CERT_FILE="${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
      mkdir -p "$HOME"
      ${lib.getExe pkgs.mihomo-tui} --version > version.txt
      grep -Fq '${pkgs.mihomo-tui.version}' version.txt
      ${lib.getExe pkgs.mihomo-tui} --help > help.txt
      grep -Fq -- '--config' help.txt
      grep -Fq -- '--runtime-config' help.txt
      # 验证配置解析；连接不存在的 Unix socket，不访问真实 API 或网络。
      if ${lib.getExe pkgs.mihomo-tui} --config ${
        (pkgs.formats.yaml { }).generate "mihomo-tui-check.yaml" {
          mihomo-api = "unix:missing.sock";
          runtime-config = false;
          ui = {
            language = "zh-CN";
            startup-tab = "Proxies";
          };
        }
      } > config-check.log 2>&1; then
        echo "Expected the isolated API connection to fail" >&2
        exit 1
      fi
      grep -Fq '`mihomo-api` unavailable' config-check.log || {
        cat config-check.log >&2
        exit 1
      }
      touch "$out"
    '';

  # 隔离 VM，不访问生产订阅、凭据或主机 TUN。
  proxy-integration = import ./proxy-test.nix { inherit pkgs lib; };

  managed-proxy-config =
    let
      file = ../system/proxy/example.yaml;
      rules = hostConfiguration.environment.etc."mihomo/rules".source;
      templates = hostConfiguration.sops.templates;
    in
    assert hostConfiguration.systemd.services.mihomo.serviceConfig.DynamicUser;
    assert hostConfiguration.systemd.services.sub-store.serviceConfig.DynamicUser;
    assert templates.mihomo-tui.mode == "0400";
    assert templates.mihomo-tui.owner == homeManagerUserConfiguration.home.username;
    assert templates.sub-store-environment.mode == "0400";
    assert hostConfiguration.services.sub-store.environmentFile == templates.sub-store-environment.path;
    assert lib.hasPrefix "/run/" templates.sub-store-environment.path;
    assert lib.hasPrefix "/run/" templates.mihomo-tui.path;
    assert !(builtins.elem "sub-store.service" hostConfiguration.systemd.services.mihomo.requires);
    assert !(builtins.elem "sub-store.service" hostConfiguration.systemd.services.mihomo.after);
    pkgs.runCommand "managed-proxy-config-check" { } ''
      export SAFE_PATHS=${lib.escapeShellArg hostConfiguration.systemd.services.mihomo.environment.SAFE_PATHS}
      # 比较公开示例与实际部署目录，拒绝多余规则、缺失文件和悬空链接。
      ${lib.getExe pkgs.yq-go} --yaml-fix-merge-anchor-to-spec=true -r '.rule-providers[].path' ${file} | sort > requested
      for path in ${rules}/*; do
        test -L "$path" && test -s "$path" || exit 1
        echo "/etc/mihomo/rules/$(basename "$path")"
      done | sort > installed
      test "$(wc -l < installed)" -eq 12
      diff -u requested installed
      mkdir state
      ${lib.getExe hostConfiguration.services.mihomo.package} -t -d "$PWD/state" -f ${file}
      touch "$out"
    '';
}
