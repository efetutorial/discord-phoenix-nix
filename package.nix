{
  lib,
  stdenv,
  callPackage,
  fetchurl,
  fetchFromGitHub,
  # Enable the Experiments page in settings
  withExperiments ? true,
}:

let
  sources = lib.importJSON ./sources.json;
  inherit (stdenv.hostPlatform) system;
  source = sources.platforms.${system} or (throw "discord-phoenix: unsupported system ${system}");

  patcher = fetchFromGitHub {
    owner = "Vendicated";
    repo = "DiscordPhoenixPatcher";
    inherit (sources.patcher) rev hash;
  };

  platform = if stdenv.hostPlatform.isDarwin then "osx" else "linux";
  architecture = if stdenv.hostPlatform.isAarch64 then "arm64" else "x64";
in
callPackage (if stdenv.hostPlatform.isDarwin then ./darwin.nix else ./linux.nix) {
  pname = "discord-phoenix";
  inherit (source) version;

  src = fetchurl {
    inherit (source) url hash;
    name = "discord-phoenix-${source.version}-${platform}-${architecture}.distro";
  };

  # Writes the patched app to ./app
  patchCommand = ''
    HOME=$TMPDIR node ${patcher}/scripts/patchDesktop.ts \
      --input $src --sha256 ${source.hash} --platform ${platform} --architecture ${architecture} \
      ${lib.optionalString (!withExperiments) "--no-experiments"} \
      --output app
  '';

  meta = {
    description = "Discord Phoenix, Discord's new native desktop client (patched with DiscordPhoenixPatcher)";
    homepage = "https://github.com/Vendicated/DiscordPhoenixPatcher";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = lib.attrNames sources.platforms;
    mainProgram = "discord-phoenix";
  };
}
