{
  description = "Discord Phoenix for NixOS";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
      packages.${system} = {
        discord-phoenix = pkgs.callPackage ./package.nix { };
        default = self.packages.${system}.discord-phoenix;
      };

      overlays.default = final: _: {
        discord-phoenix = final.callPackage ./package.nix { };
      };

      apps.${system}.default = {
        type = "app";
        program = "${self.packages.${system}.default}/bin/discord-phoenix";
        meta.description = "Run Discord Phoenix";
      };
    };
}
