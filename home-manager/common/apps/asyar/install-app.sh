runHook preInstall
mkdir -p "$out/Applications/asyar.app"
cp -R . "$out/Applications/asyar.app"
runHook postInstall
