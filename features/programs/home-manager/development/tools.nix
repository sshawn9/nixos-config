{ config, lib, ... }:
let
  inherit (config.lib.fileSources.local.xdgConfig) link;
in
{
  config = lib.mkIf config.features.programs.enable {
    xdg.configFile."just" = lib.mkIf config.package.just.enable (link "just");

    package = {
      just = lib.mkDefault true;
      watchexec = lib.mkDefault true;
      entr = lib.mkDefault true;
      tokei = lib.mkDefault true;
      sqlite = lib.mkDefault true;
      sqlitebrowser = lib.mkDefault false;
      github-desktop = lib.mkDefault false;
      rerun = lib.mkDefault false;
      foxglove-studio = lib.mkDefault false;
    };
  };
}
