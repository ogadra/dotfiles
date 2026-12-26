runHook preInstall
install -Dm755 "$src" "$out/bin/asyar-summon"
runHook postInstall
