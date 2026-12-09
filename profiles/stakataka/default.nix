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

  system.activationScripts.postActivation.text = ''
    ${config.nix.package}/bin/nix-collect-garbage --delete-older-than 1d
  '';
}
