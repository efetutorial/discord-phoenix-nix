#!/usr/bin/env bash
# Updates sources.json to the latest Phoenix builds and patcher. Needs curl, git, jq and nix.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

platforms='{}'
for target in x86_64-linux:linux:x64 aarch64-linux:linux:arm64 x86_64-darwin:osx:x64 aarch64-darwin:osx:arm64; do
  IFS=: read -r system platform arch <<<"$target"
  manifest=$(curl -fsSL "https://updates.discord.com/distributions/phoenix/manifests/latest?platform=$platform&arch=$arch&channel=development")
  version=$(jq -r '.full.host_version | map(tostring) | join(".")' <<<"$manifest")
  url=$(jq -r '.full.url' <<<"$manifest")
  hash=$(nix hash convert --hash-algo sha256 --to sri "$(jq -r '.full.package_sha256' <<<"$manifest")")
  platforms=$(jq --arg system "$system" --arg version "$version" --arg url "$url" --arg hash "$hash" \
    '.[$system] = {version: $version, url: $url, hash: $hash}' <<<"$platforms")
done

rev=$(git ls-remote https://github.com/Vendicated/DiscordPhoenixPatcher refs/heads/main | cut -f1)
patcherHash=$(nix flake prefetch --json "github:Vendicated/DiscordPhoenixPatcher/$rev" | jq -r .hash)

sources=$(jq -n --argjson platforms "$platforms" --arg rev "$rev" --arg patcherHash "$patcherHash" \
  '{platforms: $platforms, patcher: {rev: $rev, hash: $patcherHash}}')
printf '%s\n' "$sources" > sources.json
