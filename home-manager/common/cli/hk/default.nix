{ lib, pkgs, ... }:
let
  hk = "${pkgs.hk}/bin/hk";
  bash = "${pkgs.bash}/bin/bash";
  configPkl = "package://github.com/jdx/hk/releases/download/v${pkgs.hk.version}/hk@${pkgs.hk.version}#/Config.pkl";

  events = [
    "commit-msg"
    "pre-commit"
    "pre-push"
  ];
in
{
  home.packages = [ pkgs.hk ];

  programs.git.settings.hook = lib.listToAttrs (
    map (
      event:
      lib.nameValuePair "hk-${event}" {
        command = "${hk} run ${event} --from-hook" + lib.optionalString (event == "pre-commit") " --staged";
        inherit event;
      }
    ) events
  );

  xdg.configFile."hk/config.pkl".source = pkgs.replaceVars ./config.pkl {
    inherit bash configPkl;
    checkSignatures = ./check-signatures.sh;
    commitMsg = ../../modules/llm-agent/hooks/commit-msg;
    gitleaks = "${pkgs.gitleaks}/bin/gitleaks";
  };
}
