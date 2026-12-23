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
        extraInstallCommands = builtins.replaceStrings [ "@contents@" ] (map
          (import ../../../../lib/coerce-string.nix)
          [
            (contents)
          ]
        ) (builtins.readFile ./extraInstallCommands.sh);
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
    # symlinkJoin exposes version only from the pname and version arguments.
    symlinkJoin {
      inherit pname version meta;
      paths = [
        app
        summon
      ];
    };
in
if stdenvNoCC.hostPlatform.isLinux then linux else darwin
