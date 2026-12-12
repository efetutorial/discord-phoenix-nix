{
  lib,
  stdenv,
  fetchurl,
  fetchFromGitHub,
  applyPatches,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  copyDesktopItems,
  makeDesktopItem,
  nodejs_24,
  # linked libraries
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  glib,
  libgbm,
  libpulseaudio,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxkbcommon,
  libxrandr,
  nspr,
  nss,
  pango,
  systemd,
  # dlopen'd at runtime
  curl,
  fontconfig,
  gst_all_1,
  gtk3,
  libdrm,
  libGL,
  libglvnd,
  libkrb5,
  libva,
  libxcursor,
  libxi,
  libxrender,
  libxshmfence,
  pciutils,
  pipewire,
  speechd-minimal,
  vulkan-loader,
  wayland,
  # Enable the Experiments page in settings
  withExperiments ? true,
}:

let
  sources = lib.importJSON ./sources.json;

  # Skip the patch that removes the account access check.
  patcher = applyPatches {
    name = "discord-phoenix-patcher-source";
    src = fetchFromGitHub {
      owner = "Vendicated";
      repo = "DiscordPhoenixPatcher";
      inherit (sources.patcher) rev hash;
    };
    postPatch = ''
      substituteInPlace src/desktop/archive.ts \
        --replace-fail "patchPhoenixHost(bytes, hostAbi[arch]);" ""
    '';
  };

  linkedLibs = [
    stdenv.cc.cc.lib
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    glib
    libgbm
    libpulseaudio
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    nspr
    nss
    pango
    systemd
  ];

  gstPackages = with gst_all_1; [
    gstreamer
    gst-plugins-base
    gst-plugins-good
    gst-plugins-bad
    gst-plugins-ugly
    gst-libav
  ];

  runtimeLibs = linkedLibs ++ gstPackages ++ [
    curl
    fontconfig
    gtk3
    libdrm
    libGL
    libglvnd
    libkrb5
    libva
    libxcursor
    libxi
    libxrender
    libxshmfence
    pciutils
    pipewire
    speechd-minimal
    vulkan-loader
    wayland
  ];
in
stdenv.mkDerivation {
  pname = "discord-phoenix";
  inherit (sources) version;

  src = fetchurl {
    inherit (sources) url hash;
    name = "discord-phoenix-${sources.version}.distro";
  };

  dontUnpack = true;
  dontConfigure = true;
  dontStrip = true;
  dontWrapGApps = true;
  # Run autoPatchelf manually so our RPATH tweaks below are not overwritten.
  dontAutoPatchelf = true;

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
    copyDesktopItems
    nodejs_24
  ];

  # wrapGAppsHook3 adds the GStreamer plugins to GST_PLUGIN_SYSTEM_PATH_1_0
  buildInputs = linkedLibs ++ gstPackages ++ [ gtk3 ];

  # Provided by the NVIDIA driver through /run/opengl-driver
  autoPatchelfIgnoreMissingDeps = [
    "libcuda.so.1"
    "libnvidia-ml.so.1"
    "libnvidia-encode.so.1"
  ];

  buildPhase = ''
    runHook preBuild
    HOME=$TMPDIR node ${patcher}/scripts/patchDesktop.ts \
      --input $src --sha256 ${sources.hash} --platform linux --architecture x64 \
      ${lib.optionalString (!withExperiments) "--no-experiments"} \
      --output app
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/opt
    cp -r app $out/opt/discord-phoenix

    for icon in ${./icons}/*.png; do
      size=$(basename $icon .png)
      install -Dm644 $icon $out/share/icons/hicolor/$size/apps/com.discord.libdiscord.png
    done
    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "discord-phoenix";
      desktopName = "Discord Phoenix";
      genericName = "Internet Messenger";
      exec = "discord-phoenix %U";
      icon = "com.discord.libdiscord";
      startupWMClass = "com.discord.libdiscord";
      categories = [
        "Network"
        "InstantMessaging"
      ];
    })
  ];

  postFixup = ''
    autoPatchelf $out

    # The OpenH264 helper runs sandboxed and ignores LD_LIBRARY_PATH, but the
    # libopenh264 it downloads needs libstdc++. DT_RPATH also covers dlopen'd libs.
    helper=$out/opt/discord-phoenix/lib/discord-phoenix/discord-openh264-helper
    patchelf --force-rpath --set-rpath \
      "$(patchelf --print-rpath $helper):${lib.makeLibraryPath [ stdenv.cc.cc.lib ]}" $helper

    makeWrapper $out/opt/discord-phoenix/DiscordDevelopment $out/bin/discord-phoenix \
      "''${gappsWrapperArgs[@]}" \
      --prefix LD_LIBRARY_PATH : "/run/opengl-driver/lib:${lib.makeLibraryPath runtimeLibs}" \
      --set-default LIBVA_DRIVERS_PATH /run/opengl-driver/lib/dri \
      --set-default NIXOS_OZONE_WL 1
  '';

  passthru.updateScript = ./update.sh;

  meta = {
    description = "Discord Phoenix, Discord's new native desktop client (patched with DiscordPhoenixPatcher)";
    homepage = "https://github.com/Vendicated/DiscordPhoenixPatcher";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "discord-phoenix";
  };
}
