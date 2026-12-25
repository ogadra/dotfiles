{ lib, pkgs }:
path: nixValues:
let
  fill = import ./fill.nix;
  json = lib.escapeShellArg (builtins.toJSON nixValues);
  jq = "${pkgs.jq}/bin/jq";
in
(fill ./merge-json.sh
  [ "@path@" "@json@" "@jq@" ]
  [
    (path)
    (json)
    (jq)
  ]
)
