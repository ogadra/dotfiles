{
  inputs,
  profile,
  system,
  username,
  isucon ? false,
  ...
}:
let
  baseModules = [
    ./configuration.nix
    ./settings/programs/codex.nix
    ./settings/programs/obs.nix
    ./settings/security/sudo.nix
    ../common/pki.nix
    ../profiles/${profile}
  ];

  homeManagerModules = [
    inputs.home-manager.nixosModules.home-manager
    (import ../home-manager/default.nix {
      inherit
        profile
        username
        inputs
        isucon
        ;
    })
  ];

  allModules =
    baseModules
    ++ homeManagerModules
    # Redirect SNS domains to loopback during the competition
    ++ inputs.nixpkgs.lib.optional isucon {
      networking.extraHosts = builtins.readFile ./extra-hosts;
    };
in
{
  inherit system;

  specialArgs = {
    inherit
      inputs
      profile
      username
      isucon
      ;
  };

  modules = allModules;
}
