# discord-phoenix-nix

A Nix flake for [Discord Phoenix](https://github.com/Vendicated/DiscordPhoenixPatcher), Discord's new native desktop client, on NixOS.

It includes all required libraries, so video playback, hardware acceleration, screen sharing and audio work out of the box.

> [!NOTE]
> On this branch the patch that removes the account access check is disabled. Discord's own check stays in place, so Phoenix opens only for accounts Discord has given access to. Only the Experiments patch is applied.

## Usage

```sh
nix run github:efetutorial/discord-phoenix-nix/no-access-patch
```

Add it to your flake inputs:

```nix
discord-phoenix = {
  url = "github:efetutorial/discord-phoenix-nix/no-access-patch";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

Then add it to your packages:

```nix
environment.systemPackages = [ inputs.discord-phoenix.packages.${pkgs.system}.default ];
```

## Update

```sh
./update.sh
```

## Disclaimer

This project is not affiliated with Discord. Using a modified client may violate Discord's Terms of Service.
