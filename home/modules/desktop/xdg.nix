# 用户目录与默认应用。
{ lib, userConfig, ... }:
let
  directories = lib.mapAttrs (
    _: path: if lib.hasPrefix "/" path then path else "${userConfig.user.homeDirectory}/${path}"
  ) userConfig.preferences.desktop.userDirectories;
in
{
  xdg = {
    userDirs = {
      enable = true;
      createDirectories = true;
      setSessionVariables = true;
      inherit (directories)
        desktop
        documents
        download
        music
        pictures
        publicShare
        templates
        videos
        ;
    };
    mimeApps = {
      enable = true;
      defaultApplications = userConfig.preferences.desktop.defaultApplications;
    };
  };
}
