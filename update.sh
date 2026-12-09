#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl jq nix
# Updates sources.json to the latest Phoenix build and patcher commit.
set -euo pipefail
cd "$(dirname "$0")"

manifest=$(curl -fsSL 'https://updates.discord.com/distributions/phoenix/manifests/latest?platform=linux&arch=x64&channel=development')
version=$(jq -r '.full.host_version | map(tostring) | join(".")' <<<"$manifest")
url=$(jq -r '.full.url' <<<"$manifest")
hash=$(nix hash convert --hash-algo sha256 --to sri "$(jq -r '.full.package_sha256' <<<"$manifest")")

rev=$(curl -fsSL https://api.github.com/repos/Vendicated/DiscordPhoenixPatcher/commits/main | jq -r .sha)
patcherHash=$(nix flake prefetch --json "github:Vendicated/DiscordPhoenixPatcher/$rev" | jq -r .hash)

jq -n --arg version "$version" --arg url "$url" --arg hash "$hash" \
  --arg rev "$rev" --arg patcherHash "$patcherHash" \
  '{version: $version, url: $url, hash: $hash, patcher: {rev: $rev, hash: $patcherHash}}' > sources.json

echo "discord-phoenix $version (patcher ${rev:0:7})"
