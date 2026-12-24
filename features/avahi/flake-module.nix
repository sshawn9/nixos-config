{
  flake = {
    nixosModules.avahi = ./nixos.nix;
    homeModules.avahi = ./options.nix;
  };
}
