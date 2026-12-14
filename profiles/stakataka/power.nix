{ ... }:
{
  # Blocks sleep and lid-close sleep on both AC and battery so WiFi and background work carry on; postActivation because nix-darwin skips custom-named scripts
  system.activationScripts.postActivation.text = builtins.readFile ./power.sh;
}
