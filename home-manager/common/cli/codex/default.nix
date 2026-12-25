{
  inputs,
  lib,
  pkgs,
  isucon ? false,
  ...
}:
let
  shared = ../../modules/llm-agent;
  codex-unwrapped =
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex.overrideAttrs
      (old: {
        patches = (old.patches or [ ]) ++ [
          ./patches/codex-status-line-used-limits.patch
        ];
      });
  codex-config-python = pkgs.python3.withPackages (ps: [ ps.tomlkit ]);
  merge-codex-config = pkgs.writeShellScript "merge-codex-config" (
    builtins.replaceStrings [ "@codex-config-python@" "@merge-config@" "@ogadra-config@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (codex-config-python)
        (./merge-config.py)
        (./ogadra.config.toml)
      ]
    ) (builtins.readFile ./merge-codex-config.sh)
  );
  codex-wrapper = pkgs.writeShellScriptBin "codex" (
    builtins.replaceStrings [ "@binPath@" "@hkProfile@" "@codex-unwrapped@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (lib.makeBinPath [
          pkgs.bash
          pkgs.git
          pkgs.jq
          pkgs.mpv
          inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.ccusage
        ])
        (lib.optionalString (!isucon) "export HK_PROFILE=llm-agent")
        (codex-unwrapped)
      ]
    ) (builtins.readFile ./codex.sh)
  );
  # Codex applies updatedInput only alongside permissionDecision allow, which rtk's hook output leaves out
  rtk-hook = pkgs.writeShellScript "codex-rtk-hook" (
    builtins.replaceStrings [ "@bash@" "@rtk-hook@" "@jq@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (pkgs.bash)
        (shared + "/scripts/rtk-hook.sh")
        (pkgs.jq)
      ]
    ) (builtins.readFile ./codex-rtk-hook.sh)
  );
  block-herdr-workspace-hook = pkgs.writeShellScript "codex-block-herdr-workspace-hook" (
    builtins.replaceStrings [ "@jq@" "@bash@" "@block-herdr-workspace@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (pkgs.jq)
        (pkgs.bash)
        (shared + "/scripts/block-herdr-workspace.sh")
      ]
    ) (builtins.readFile ./codex-block-herdr-workspace-hook.sh)
  );
  hooksJson = builtins.toJSON {
    hooks.PreToolUse = [
      {
        matcher = "Bash";
        hooks = [
          {
            type = "command";
            command = "${block-herdr-workspace-hook}";
          }
          {
            type = "command";
            command = "${rtk-hook}";
          }
        ];
      }
    ];
  };
  codex = pkgs.symlinkJoin {
    name = "codex-wrapped";
    paths = [
      codex-wrapper
      codex-unwrapped
    ];
  };
  # Devin also scans ~/.codex/skills, and a second copy there splits the skill name, so this copy stays in ~/.agents/skills.
  questionSkills = import (shared + "/skill-questions.nix") {
    inherit pkgs lib isucon;
    questions = ./questions.md;
  };
in
{
  imports = [ (shared + "/agents-skills.nix") ];

  home.packages = [ codex ];

  home.file = {
    ".codex/RTK.md".source = ../rtk/RTK.md;
    ".codex/hooks.json".text = hooksJson;
    ".codex/packages/standalone/current/codex".source = codex + "/bin/codex";
    ".codex/rules/default.rules" = {
      source = ./default.rules;
      force = true;
    };
    ".codex/config/.gitconfig".source = shared + "/.gitconfig";
    ".codex/AGENTS.md".source = import (shared + "/agents-md.nix") {
      inherit pkgs isucon;
      questions = ./questions.md;
    };
  }
  // lib.mapAttrs' (
    path: source: lib.nameValuePair ".agents/skills/${path}" { inherit source; }
  ) questionSkills;

  home.activation = {
    writeCodexConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] (
      builtins.replaceStrings [ "@merge-codex-config@" ] (map (import ../../../../lib/coerce-string.nix) [
        (merge-codex-config)
      ]) (builtins.readFile ./writeCodexConfig.sh)
    );
    enableCodexRemoteControl = lib.hm.dag.entryAfter [ "writeCodexConfig" ] (
      builtins.replaceStrings [ "@codex@" ] (map (import ../../../../lib/coerce-string.nix) [
        (codex)
      ]) (builtins.readFile ./enableCodexRemoteControl.sh)
    );
  };
}
