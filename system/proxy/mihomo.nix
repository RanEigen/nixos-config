# Only integrate the upstream service and immutable rule resources.
{ lib, pkgs, ... }:
let
  rules = import ./rules.nix { inherit pkgs lib; };
in
{
  services.mihomo = {
    enable = true;
    tunMode = true;
    webui = pkgs.metacubexd;
    # The host explicitly selects a private runtime configFile.
  };

  environment.etc."mihomo/rules".source = rules;

  systemd.services.mihomo = {
    environment.SAFE_PATHS = "${rules}:/etc/mihomo/rules";
    serviceConfig = {
      Restart = "on-failure";
      RestartSec = "5s";
      StateDirectoryMode = "0700";
      # Upstream may print subscription URLs. Keep application output private.
      StandardOutput = "null";
      StandardError = "null";
    };
  };
}
