{
  inputs,
  lib,
  pkgs,
  isucon ? false,
  ...
}:
let
  fill = import ../../../../lib/fill.nix;
  localServices = import ../../../../lib/local-services.nix;
  shared = ../../modules/llm-agent;
  # pre-bash.sh loads every guard beside itself, so hooks.nix installs the tree here and hooks.ts runs it from here
  scriptsPrefix = ".pi/agent/scripts";
  # The provider key and model id in models.json; strata serve reports this id
  provider = "strata";
  model = "strata";
  pi-unwrapped = inputs.pi.packages.${pkgs.stdenv.hostPlatform.system}.default;
  ensureStrata = pkgs.writeShellScript "pi-ensure-strata" (
    fill ./ensureStrata.sh
      [
        "@systemd@"
        "@port@"
        "@autostart@"
      ]
      [
        (pkgs.systemd)
        (toString localServices.strataPort)
        (if isucon then "0" else "1")
      ]
  );
  strataExtension = pkgs.replaceVars ./extensions/strata.ts {
    inherit ensureStrata provider;
  };
  coauthorExtension = pkgs.replaceVars ./extensions/coauthor.ts {
    inherit provider;
  };
  # HK_PROFILE=llm-agent checks commit subjects, and the gitconfig keeps push.default at nothing inside Pi
  pi = pkgs.symlinkJoin {
    name = "pi-wrapped";
    paths = [ pi-unwrapped ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild =
      fill ./postBuild.sh
        [ "@hkProfile@" ]
        [ (lib.optionalString (!isucon) "--set HK_PROFILE llm-agent") ];
  };
  hooksConfig = import ./hooks.nix {
    inherit
      pkgs
      inputs
      isucon
      scriptsPrefix
      ;
  };
  agentsMd = import (shared + "/agents-md.nix") {
    inherit pkgs isucon;
    questions = ./questions.md;
  };
  # Pi keeps a literal @RTK.md, so the rtk rules are spliced into the context file the model reads
  agentsMdText =
    if isucon then
      agentsMd
    else
      pkgs.runCommand "pi-AGENTS.md" { } (
        fill ./agentsMdText.sh
          [
            "@python3@"
            "@splice-rtk@"
            "@agentsMd@"
            "@RTK@"
          ]
          [
            (pkgs.python3)
            (../grok/scripts/splice-rtk.py)
            (agentsMd)
            (../rtk/RTK.md)
          ]
      );
  questionSkills = import (shared + "/skill-questions.nix") {
    inherit pkgs lib isucon;
    questions = ./questions.md;
  };
in
{
  imports = [ (shared + "/agents-skills.nix") ];

  home.packages = [ pi ];

  home.file = {
    # Dummy key so a keyless server shows up in /model; the port and context come from lib/local-services.nix
    ".pi/agent/models.json".source = pkgs.replaceVars ./models.json {
      strataPort = toString localServices.strataPort;
      strataContext = toString localServices.strataContext;
    };
    ".pi/agent/config/.gitconfig".source = shared + "/.gitconfig";
    ".pi/agent/AGENTS.md".source = agentsMdText;
    ".pi/agent/extensions/coauthor.ts".source = coauthorExtension;
    ".pi/agent/extensions/hooks.ts".source = pkgs.replaceVars ./extensions/hooks.ts {
      inherit scriptsPrefix;
    };
    ".pi/agent/extensions/question.ts".source = ./extensions/question.ts;
    ".pi/agent/extensions/status.ts".source = ./extensions/status.ts;
    ".pi/agent/extensions/strata.ts".source = strataExtension;
  }
  // lib.optionalAttrs (!isucon) {
    ".pi/agent/RTK.md".source = ../rtk/RTK.md;
  }
  // lib.mapAttrs' (
    path: source: lib.nameValuePair ".pi/agent/skills/${path}" { inherit source; }
  ) questionSkills
  // hooksConfig.scripts;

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
