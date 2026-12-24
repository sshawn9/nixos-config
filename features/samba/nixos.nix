{
  config,
  lib,
  pkgs,
  ...
}:
let
  primaryUser = config.common.primaryUser;
in
{
  imports = [ ./options.nix ];

  config = lib.mkIf config.features.samba.enable {
    services.samba = {
      enable = lib.mkDefault true;
      package = lib.mkDefault pkgs.unstable.samba;
      openFirewall = lib.mkDefault true;
      nmbd.enable = lib.mkDefault false;
      winbindd.enable = lib.mkDefault false;

      # 首次使用时，为主用户设置 Samba 密码：sudo smbpasswd -a <用户名>。
      settings.Public = lib.mkIf (config.services.samba.enable && primaryUser != null) {
        path = lib.mkDefault "${config.users.users.${primaryUser}.home}/Public";
        browseable = lib.mkDefault "yes";
        "read only" = lib.mkDefault "no";
        "guest ok" = lib.mkDefault "no";
        "valid users" = lib.mkDefault primaryUser;
      };
    };
  };
}
