# Based on https://github.com/NixOS/nixpkgs/pull/597185.
{
  lib,
  stdenvNoCC,
  fetchurl,
  undmg,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "rex-terminal";
  version = "1.0.0-2275";

  src = fetchurl {
    url = "https://blob.superlogical.com/public/rex-app/stable/Rex-${finalAttrs.version}.dmg";
    hash = "sha256-bDkZ7sG1zKglqY/LvMSTadlmOuCRzz7IHbShTUCkbb0=";
  };

  nativeBuildInputs = [undmg];
  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  # Preserve the vendor signatures on the app and its embedded server.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications" "$out/bin"
    cp -R Rex.app "$out/Applications/"
    cli="Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
    test -x "$out/$cli"
    ln -s "../$cli" "$out/bin/rex"
    runHook postInstall
  '';

  meta = {
    description = "Native terminal emulator and multiplexer client for macOS";
    homepage = "https://www.superlogical.com/rex";
    license = lib.licenses.unfree;
    platforms = lib.platforms.darwin;
    sourceProvenance = with lib.sourceTypes; [binaryNativeCode];
    mainDarwinApp = "Rex.app";
    mainProgram = "rex";
  };
})
