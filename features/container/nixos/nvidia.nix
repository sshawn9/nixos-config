{
  config,
  lib,
  pkgs,
  ...
}:
{
  config = lib.mkIf config.features.container.enable {
    hardware.nvidia-container-toolkit = {
      enable = lib.mkDefault (
        (
          config.virtualisation.docker.enable
          || config.virtualisation.docker.rootless.enable
          || config.virtualisation.podman.enable
        )
        && config.hardware.nvidia.enabled
      );
      package = lib.mkDefault pkgs.unstable.nvidia-container-toolkit;

      # The CDI generator omits NVIDIA's Vulkan/EGL discovery manifests.
      # https://github.com/NixOS/nixpkgs/issues/529876
      mounts = lib.optionals config.hardware.nvidia-container-toolkit.enable [
        {
          hostPath = "${config.hardware.nvidia.package}/share/vulkan/icd.d/nvidia_icd.json";
          containerPath = "/etc/vulkan/icd.d/nvidia_icd.json";
        }
        {
          hostPath = "${config.hardware.nvidia.package}/share/glvnd/egl_vendor.d/10_nvidia.json";
          containerPath = "/usr/share/glvnd/egl_vendor.d/10_nvidia.json";
        }
      ];
    };
  };
}
