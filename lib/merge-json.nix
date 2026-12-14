{ lib, pkgs }:
path: nixValues:
let
  json = lib.escapeShellArg (builtins.toJSON nixValues);
  jq = "${pkgs.jq}/bin/jq";
in
(builtins.replaceStrings [ "@0@" "@1@" "@2@" ] (map (import ./coerce-string.nix) [
  (path)
  (json)
  (jq)
]) (builtins.readFile ./merge-json.sh))
