{ lib, ... }:
{
  options.features.samba.enable = lib.mkEnableOption "Samba file sharing";
}
