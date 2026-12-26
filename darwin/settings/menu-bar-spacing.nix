{ config, lib, ... }:
let
  fill = import ../../lib/fill.nix;
  user = lib.escapeShellArg config.system.primaryUser;
in
{
  # macOS's own menu bar icons ignore both keys, and AppKit reads them only from the current-host global domain.
  system.activationScripts.postActivation.text =
    fill ./menu-bar-spacing.sh
      [ "@user@" ]
      [
        (user)
      ];
}
