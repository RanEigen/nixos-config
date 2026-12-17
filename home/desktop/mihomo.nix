{ hostConfig, ... }:
{
  xdg.desktopEntries.metacubexd = {
    name = "MetaCubeXD";
    comment = "Mihomo proxy dashboard";
    exec = "xdg-open ${hostConfig.proxy.dashboardUrl}";
    terminal = false;
    categories = [ "Network" ];
  };
}
