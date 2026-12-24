{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [ ./options.nix ];

  config = lib.mkIf config.features.llama-cpp.enable {
    package.llama-cpp = {
      enable = lib.mkDefault true;
      package = lib.mkDefault (
        pkgs.unstable.llama-cpp.override {
          cudaSupport = true;
        }
      );
    };
  };
}
