{
  stdenvNoCC,
  makeWrapper,
  nodejs_24,
  rcodesign,
  # passed by package.nix
  pname,
  version,
  src,
  patchCommand,
  meta,
}:

stdenvNoCC.mkDerivation {
  inherit
    pname
    version
    src
    meta
    ;

  dontUnpack = true;
  dontConfigure = true;
  # Changing the bundle after installPhase would break its signature.
  dontFixup = true;

  nativeBuildInputs = [
    makeWrapper
    nodejs_24
    rcodesign
  ];

  buildPhase = ''
    runHook preBuild
    ${patchCommand}

    # Patching invalidates Discord's signature, and Apple Silicon refuses to run
    # code without a valid one, so sign the bundle ad hoc. Discord's own
    # entitlements are tied to its team ID and must be replaced.
    bundle="app/Discord Development.app"
    rm -f "$bundle"/Contents/{embedded.provisionprofile,CodeResources}
    signArgs=(--entitlements-xml-file ${./entitlements.plist})
    for helper in "$bundle"/Contents/{Frameworks,Helpers}/*.app; do
      signArgs+=(--entitlements-xml-file "''${helper#"$bundle"/}:${./entitlements.plist}")
    done
    rcodesign sign "''${signArgs[@]}" "$bundle"
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/Applications
    cp -r "app/Discord Development.app" $out/Applications/
    makeWrapper "$out/Applications/Discord Development.app/Contents/MacOS/Discord Development" \
      $out/bin/discord-phoenix
    runHook postInstall
  '';
}
