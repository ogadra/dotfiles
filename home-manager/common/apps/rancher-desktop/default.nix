{
  config,
  lib,
  nixLib,
  ...
}:
let
  version = (import ./gui.nix).targets.aarch64-darwin.version;
  dmgUrl = "https://github.com/rancher-sandbox/rancher-desktop/releases/download/v${version}/Rancher.Desktop-${version}.aarch64.dmg";
  dmgSha256 = "17b93863838fc3860d4adb0fa58a76a283011c3ea8743205b306e23f5282c671";
  settingsFile = "$HOME/Library/Preferences/rancher-desktop/settings.json";

  defaultsProfile = {
    version = 19;
    containerEngine.name = "moby";
    kubernetes.enabled = false;
    application.startInBackground = true;
    application.pathManagementStrategy = "manual";
    application.telemetry.enabled = false;
    application.updater.enabled = false;
    virtualMachine.memoryInGB = 28;
  };
in
{
  home.sessionPath = [ "$HOME/.rd/bin" ];

  home.file."Library/Preferences/io.rancherdesktop.profile.defaults.plist".text =
    lib.generators.toPlist { escape = true; }
      defaultsProfile;

  launchd.agents.rancher-desktop = {
    enable = true;
    config = {
      ProgramArguments = [
        "/usr/bin/open"
        "-g"
        "-a"
        "Rancher Desktop"
      ];
      RunAtLoad = true;
    };
  };

  home.activation.installRancherDesktop = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings
      [ "@stateHome@" "@version@" "@dmgUrl@" "@dmgSha256@" "@settingsFile@" "@mergeSettings@" ]
      (map (import ../../../../lib/coerce-string.nix) [
        (config.xdg.stateHome)
        (version)
        (dmgUrl)
        (dmgSha256)
        (settingsFile)
        (nixLib.mergeJson settingsFile {
          application.startInBackground = true;
          virtualMachine.memoryInGB = 28;
        })
      ])
      (builtins.readFile ./installRancherDesktop.sh)
  );
}
