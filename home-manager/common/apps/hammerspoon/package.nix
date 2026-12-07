{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  version,
  zipUrl,
  zipSha256,
}:
stdenvNoCC.mkDerivation {
  pname = "hammerspoon";
  inherit version;

  src = fetchurl {
    url = zipUrl;
    sha256 = zipSha256;
  };

  nativeBuildInputs = [ unzip ];
  sourceRoot = "Hammerspoon.app";

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications/Hammerspoon.app"
    cp -R . "$out/Applications/Hammerspoon.app"
    runHook postInstall
  '';

  dontFixup = true;

  meta = {
    description = "Staggeringly powerful macOS desktop automation with Lua";
    homepage = "https://www.hammerspoon.org/";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = lib.platforms.darwin;
  };
}
