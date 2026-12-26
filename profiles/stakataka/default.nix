{
  config,
  inputs,
  pkgs,
  username,
  ...
}:
let
  fill = import ../../lib/fill.nix;
in
{
  imports = [
    ./power.nix
  ];

  networking.hostName = "stakataka";
  nix.settings.cores = 12;

  system.activationScripts.postActivation.text =
    fill ./nix-gc.sh
      [ "@nixPackage@" ]
      [
        (config.nix.package)
      ];
}
