{ ... }:
{
  # com.apple.universalaccess only takes writes through defaults -currentHost; see https://github.com/LnL7/nix-darwin/issues/1049
  system.activationScripts.postActivation.text = builtins.readFile ./universal-access.sh;
}
