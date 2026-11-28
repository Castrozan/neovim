{
  description = "Neovim and LazyVim configuration for Home Manager";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
    }:
    {
      homeManagerModules.default = import ./neovim-home-manager.nix;

      checks =
        nixpkgs.lib.genAttrs
          [
            "x86_64-linux"
            "aarch64-darwin"
          ]
          (
            system:
            import ./__tests__/checks.nix {
              pkgs = nixpkgs.legacyPackages.${system};
              inherit home-manager;
              neovimModule = self.homeManagerModules.default;
            }
          );
    };
}
