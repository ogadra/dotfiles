{ inputs, pkgs, ... }:
{
  home.packages = [ inputs.pi.packages.${pkgs.stdenv.hostPlatform.system}.default ];

  # Dummy key so a keyless server shows up in /model; 65536 tokens is the --context strata-serve installs with
  home.file.".pi/agent/models.json".source = ./models.json;
}
