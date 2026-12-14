{ config, lib, ... }:
let
  version = (import ./gui.nix).targets.aarch64-darwin.version;
  dmgUrl = "https://dbeaver.io/files/${version}/dbeaver-ce-${version}-macos-aarch64.dmg";
  dmgSha256 = "039e17ab96283211c8a649da4612036f305fe51978c84e4f7bf171cc95ec7eda";
in
{
  home.activation.installDBeaver = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@stateHome@" "@version@" "@dmgUrl@" "@dmgSha256@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (config.xdg.stateHome)
        (version)
        (dmgUrl)
        (dmgSha256)
      ]
    ) (builtins.readFile ./installDBeaver.sh)
  );
}
