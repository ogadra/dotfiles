{
  config,
  inputs,
  pkgs,
  username,
  ...
}:
{
  imports = [
    ./power.nix
  ];

  networking.hostName = "stakataka";
  nix.settings.cores = 12;

  system.activationScripts.postActivation.text =
    builtins.replaceStrings [ "@0@" ] [ (config.nix.package) ]
      (builtins.readFile ./nix-gc.sh);
}
