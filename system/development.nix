{ userConfig, ... }:
{
  home-manager.users.${userConfig.user.userName}.imports = [ ../home/development.nix ];
}
