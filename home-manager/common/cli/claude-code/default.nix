{
  inputs,
  lib,
  pkgs,
  isucon ? false,
  ...
}:
let
  shared = ../../modules/llm-agent;
  system = pkgs.stdenv.hostPlatform.system;
  claude-code-unwrapped = inputs.llm-agents.packages.${system}.claude-code;
  claude-code = pkgs.symlinkJoin {
    name = "claude-code-wrapped";
    paths = [ claude-code-unwrapped ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = builtins.replaceStrings [ "@hkProfile@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (lib.optionalString (!isucon) "--set HK_PROFILE llm-agent")
      ]
    ) (builtins.readFile ./postBuild.sh);
  };
  hooksConfig = import ./hooks.nix { inherit pkgs inputs isucon; };

  settingsJson = builtins.toJSON (import ./settings.nix { inherit hooksConfig isucon; });
  skills = import (shared + "/skills.nix") { inherit lib isucon; };
  # @questions@ is filled from this agent's questions.md. The shared skill list leaves these two files out.
  questionSkills = import (shared + "/skill-questions.nix") {
    inherit pkgs lib isucon;
    questions = ./questions.md;
  };
  plainSkills = removeAttrs skills [
    "orchestrator/SKILL.md"
    "review/SKILL.md"
  ];
in
{
  home.packages = [ claude-code ];

  home.file = {
    ".claude/settings.json".text = settingsJson;
    ".claude/themes/nerv.json".source = ./themes/nerv.json;
    ".claude/config/.gitconfig".source = shared + "/.gitconfig";
    ".claude/CLAUDE.md".source = import (shared + "/agents-md.nix") {
      inherit pkgs isucon;
      questions = ./questions.md;
    };
  }
  // lib.mapAttrs' (path: source: lib.nameValuePair ".claude/skills/${path}" { inherit source; }) (
    plainSkills // questionSkills
  )
  // hooksConfig.scripts;

  # Claude has no setting to disable the workspace trust dialog; accepted trust propagates to subdirectories, so seed it for the home and ghq roots.
  home.activation = lib.mkIf isucon {
    acceptClaudeWorkspaceTrust = lib.hm.dag.entryAfter [ "writeBoundary" ] (
      builtins.replaceStrings [ "@jq@" ] (map (import ../../../../lib/coerce-string.nix) [
        (pkgs.jq)
      ]) (builtins.readFile ./acceptClaudeWorkspaceTrust.sh)
    );
  };
}
