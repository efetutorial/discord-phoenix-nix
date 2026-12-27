# discord-phoenix-nix

A Nix flake for [Discord Phoenix](https://github.com/Vendicated/DiscordPhoenixPatcher), Discord's new native desktop client, on Linux and macOS.

On Linux it includes all required libraries, so video playback, hardware acceleration, screen sharing and audio work out of the box.

## Supported systems

| System           | Notes                                                                |
| ---------------- | -------------------------------------------------------------------- |
| `x86_64-linux`   |                                                                      |
| `aarch64-linux`  | Discord rarely updates this build, so it is older than the others    |
| `aarch64-darwin` | Signed ad hoc, because patching invalidates Discord's signature      |
| `x86_64-darwin`  | Same as above; uses nixpkgs 26.05, the last release for Intel Macs   |

## Usage

```sh
nix run github:efetutorial/discord-phoenix-nix
```

Add it to your flake inputs:

```nix
discord-phoenix = {
  url = "github:efetutorial/discord-phoenix-nix";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

Then add it to your packages:

```nix
environment.systemPackages = [ inputs.discord-phoenix.packages.${pkgs.system}.default ];
```

This works in both NixOS and nix-darwin configurations.

## Disclaimer

This project is not affiliated with Discord. Using a modified client may violate Discord's Terms of Service.
