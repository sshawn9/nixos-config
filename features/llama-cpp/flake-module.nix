{
  flake = {
    nixosModules.llama-cpp = ./nixos.nix;
    homeModules.llama-cpp = ./home-manager.nix;
  };
}
