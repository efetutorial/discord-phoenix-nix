{
  description = "Discord Phoenix for Linux and macOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Last nixpkgs release that supports Intel Macs
    nixpkgs-x86_64-darwin.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-x86_64-darwin,
    }:
    let
      nixpkgsFor = {
        x86_64-linux = nixpkgs;
        aarch64-linux = nixpkgs;
        aarch64-darwin = nixpkgs;
        x86_64-darwin = nixpkgs-x86_64-darwin;
      };
      forAllSystems = f: builtins.mapAttrs f nixpkgsFor;
    in
    {
      packages = forAllSystems (
        system: nixpkgs':
        let
          pkgs = import nixpkgs' {
            inherit system;
            config.allowUnfree = true;
          };
        in
        {
          discord-phoenix = pkgs.callPackage ./package.nix { };
          default = self.packages.${system}.discord-phoenix;
        }
      );

      overlays.default = final: _: {
        discord-phoenix = final.callPackage ./package.nix { };
      };

      apps = forAllSystems (
        system: _: {
          default = {
            type = "app";
            program = "${self.packages.${system}.default}/bin/discord-phoenix";
            meta.description = "Run Discord Phoenix";
          };
        }
      );
    };
}
