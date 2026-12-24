{ lib, ... }:
{
  options.features.avahi.enable = lib.mkEnableOption "Avahi mDNS and service discovery";
}
