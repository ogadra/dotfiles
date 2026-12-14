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

  system.activationScripts.postActivation.text = builtins.replaceStrings [ "@nixPackage@" ] (map
    (import ../../lib/coerce-string.nix)
    [
      (config.nix.package)
    ]
  ) (builtins.readFile ./nix-gc.sh);
}
