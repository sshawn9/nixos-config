{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [ ./options.nix ];

  # 上游 settings 的原始 attrs 类型不处理逐项 mkDefault／mkForce。
  options.services.llama-cpp.settings = lib.mkOption {
    type = lib.types.submodule {
      _module.freeformType = lib.mkIf config.features.llama-cpp.enable (
        lib.mkForce (lib.types.attrsOf lib.types.anything)
      );
    };
  };

  config = lib.mkIf config.features.llama-cpp.enable {
    services.llama-cpp = {
      enable = lib.mkDefault true;
      package = lib.mkDefault (
        pkgs.unstable.llama-cpp.override {
          cudaSupport = true;
        }
      );
      # 模型由具体主机通过 settings.model 等原生参数指定。
      settings = {
        ctx-size = lib.mkDefault 8192;
        parallel = lib.mkDefault 1;
        flash-attn = lib.mkDefault "auto";
        n-gpu-layers = lib.mkDefault "auto";
        jinja = lib.mkDefault true;
        metrics = lib.mkDefault true;
      };
    };
  };
}
