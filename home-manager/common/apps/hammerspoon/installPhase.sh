runHook preInstall
mkdir -p "$out/Applications/Hammerspoon.app"
cp -R . "$out/Applications/Hammerspoon.app"
runHook postInstall
