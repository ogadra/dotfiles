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

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/Applications/asyar.app"
      cp -R . "$out/Applications/asyar.app"
      runHook postInstall
    '';

    dontFixup = true;
  };

  linux =
    let
      src = fetchurl files.app;
      contents = appimageTools.extract { inherit pname version src; };

      app = appimageTools.wrapType2 {
        inherit pname version src;
        extraInstallCommands = ''
          install -Dm444 -t "$out/share/applications" ${contents}/usr/share/applications/*.desktop
          cp -r ${contents}/usr/share/icons "$out/share/icons"
        '';
      };

      summon = stdenv.mkDerivation {
        pname = "asyar-summon";
        inherit version;
        src = fetchurl files.summon;
        dontUnpack = true;
        nativeBuildInputs = [ autoPatchelfHook ];
        buildInputs = [ (lib.getLib stdenv.cc.cc) ];
        installPhase = ''
          runHook preInstall
          install -Dm755 "$src" "$out/bin/asyar-summon"
          runHook postInstall
        '';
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
if stdenvNoCC.hostPlatform.isDarwin then darwin else linux
