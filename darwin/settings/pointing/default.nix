{ ... }:
{
  imports = [
    ./mouse.nix
    ./trackpad.nix
  ];

  system.activationScripts.postActivation.text = builtins.readFile ./cursor-magnification.sh;
}
