{
  flake = {
    nixosModules.samba = ./nixos.nix;
    homeModules.samba = ./options.nix;
  };
}
