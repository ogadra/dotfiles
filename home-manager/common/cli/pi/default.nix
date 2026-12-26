{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  fill = import ../../../../lib/fill.nix;
  # The provider key and model id in models.json; strata serve reports this id
  provider = "strata";
  model = "strata";
in
{
  home.packages = [ inputs.pi.packages.${pkgs.stdenv.hostPlatform.system}.default ];

  # Dummy key so a keyless server shows up in /model; 65536 tokens is the --context strata-serve installs with
  home.file.".pi/agent/models.json".source = ./models.json;

  # Pi rewrites settings.json, so set the startup model in place and keep the keys it owns
  home.activation.mergePiSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    fill ./mergePiSettings.sh
      [ "@jq@" "@provider@" "@model@" ]
      [
        (pkgs.jq)
        (provider)
        (model)
      ]
  );
}
