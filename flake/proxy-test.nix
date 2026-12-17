# Minimal native-service smoke test; no custom publisher/cache-repair workflow.
{ pkgs, lib }:
let
  fixture = pkgs.runCommand "mihomo-smoke.yaml" { nativeBuildInputs = [ pkgs.yq-go ]; } ''
    yq '
      .secret = "test-only" |
      .external-controller = "127.0.0.1:19090" |
      .tun.enable = false |
      .dns.enable = false |
      .proxy-providers.main.url = "http://127.0.0.1:9/test-only"
    ' ${../system/proxy/example.yaml} > "$out"
  '';
in
pkgs.testers.runNixOSTest {
  name = "native-proxy-smoke";
  nodes.machine = {
    imports = [
      ../system/proxy/mihomo.nix
      ../system/proxy/sub-store.nix
    ];
    services = {
      mihomo.configFile = fixture;
      sub-store = {
        enable = true;
        environmentFile = toString (
          pkgs.writeText "sub-store-smoke.env" "SUB_STORE_FRONTEND_BACKEND_PATH=/${lib.concatStrings (lib.replicate 64 "e")}\n"
        );
      };
    };
    environment.systemPackages = [ pkgs.curl ];
    virtualisation.memorySize = 1024;
  };
  testScript = ''
    import json
    start_all()
    machine.wait_for_unit("mihomo.service")
    machine.wait_for_unit("sub-store.service")
    machine.wait_for_open_port(19090)
    machine.wait_for_open_port(3001)
    machine.succeed("curl --noproxy '*' -fsS http://127.0.0.1:3001/ >/dev/null")
    machine.succeed("test $(curl --noproxy '*' -s -o /dev/null -w '%{http_code}' http://127.0.0.1:19090/version) = 401")
    result = json.loads(machine.succeed(
        "curl --noproxy '*' -fsS -H 'Authorization: Bearer test-only' http://127.0.0.1:19090/proxies"))
    groups = {name for name, value in result["proxies"].items()
              if value["type"] in ["Selector", "URLTest"] and name != "GLOBAL"}
    assert groups == {"周边低延迟", "国内节点", "欧洲节点", "美国节点", "直连"}, groups
  '';
}
