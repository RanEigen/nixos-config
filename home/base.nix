{ lib, userConfig, ... }:
{
  imports = [
    ./terminal
    ./git.nix
  ];
  home.homeDirectory = userConfig.user.homeDirectory;
  home.stateVersion = userConfig.user.homeManagerStateVersion;
  programs.home-manager.enable = true;
  # 版本继承系统；保留用户 CLI 的特性范围，避免继承 daemon 的额外实验选项。
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  xdg.configFile."nixpkgs/config.nix".text = lib.generators.toPretty { } userConfig.nix.nixpkgsConfig;
}
