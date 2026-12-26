{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  appimageTools,
  autoPatchelfHook,
  symlinkJoin,
}:
let
  fill = import ../../../../lib/fill.nix;
  pname = "asyar";
  manifest = lib.importJSON ./manifest.json;
  inherit (manifest) version;
  files =
    manifest.platforms.${stdenvNoCC.hostPlatform.system}
      or (throw "asyar: unsupported system ${stdenvNoCC.hostPlatform.system}");

  meta = {
    description = "Extensible launcher and productivity toolbox";
    homepage = "https://asyar.org/";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames manifest.platforms;
    mainProgram = "asyar";
  };

  darwin = stdenvNoCC.mkDerivation {
    inherit pname version meta;
    src = fetchurl files.app;
    sourceRoot = "asyar.app";

    installPhase = builtins.readFile ./install-app.sh;

    dontFixup = true;
  };

  linux =
    let
      src = fetchurl files.app;
      contents = appimageTools.extract { inherit pname version src; };

      app = appimageTools.wrapType2 {
        inherit pname version src;
        extraInstallCommands =
          fill ./extraInstallCommands.sh
            [ "@contents@" ]
            [
              (contents)
            ];
      };

      summon = stdenv.mkDerivation {
        pname = "asyar-summon";
        inherit version;
        src = fetchurl files.summon;
        dontUnpack = true;
        nativeBuildInputs = [ autoPatchelfHook ];
        buildInputs = [ (lib.getLib stdenv.cc.cc) ];
        installPhase = builtins.readFile ./install-summon.sh;
      };
    in
    symlinkJoin {
      name = "${pname}-${version}";
      paths = [
        app
        summon
      ];
      inherit meta;
    };
in
if stdenvNoCC.hostPlatform.isLinux then linux else darwin
