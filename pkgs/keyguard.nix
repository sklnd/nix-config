{
  lib,
  stdenvNoCC,
  fetchurl,
  undmg,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "keyguard";
  version = "3.10.0";

  src = fetchurl {
    url = "https://github.com/AChep/keyguard-app/releases/download/r20261127/Keyguard-${finalAttrs.version}-apple.dmg";
    hash = "sha256-n2gzf12LDXJ96YTc5isZTaZnXlnqMn1XegUg5ErA9y8=";
  };

  nativeBuildInputs = [undmg];
  sourceRoot = ".";
  dontBuild = true;
  # Preserve the upstream app bundle and its signature.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications"
    cp -R Keyguard.app "$out/Applications/"
    runHook postInstall
  '';

  meta = {
    description = "Desktop client for the Bitwarden platform";
    homepage = "https://github.com/AChep/keyguard-app";
    license = lib.licenses.unfree;
    platforms = ["aarch64-darwin"];
    sourceProvenance = with lib.sourceTypes; [binaryNativeCode binaryBytecode];
  };
})
