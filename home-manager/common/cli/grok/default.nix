{
  inputs,
  lib,
  pkgs,
  isucon ? false,
  ...
}:
let
  shared = ../../modules/llm-agent;
  # Pager 1.0.45 from grok-build 2bdd1d6 (2026-09-29), so emacs-keys.patch can apply.
  grok-unwrapped = pkgs.callPackage ./package.nix { src = inputs.grok-build; };
  grok = pkgs.symlinkJoin {
    name = "grok-wrapped";
    paths = [ grok-unwrapped ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    # 1 is truthy: any value other than 0/false/off/no/empty skips the launch-time self-update.
    postBuild = builtins.replaceStrings [ "@hkProfile@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (lib.optionalString (!isucon) "--set HK_PROFILE llm-agent")
      ]
    ) (builtins.readFile ./postBuild.sh);
  };

  hooksConfig = import ./hooks.nix { inherit pkgs inputs isucon; };
  permissions = import ./permissions.nix { inherit isucon; };
  agentsMd = import (shared + "/agents-md.nix") {
    inherit pkgs isucon;
    questions = ./questions.md;
  };
  # Grok inserts the file as text and does not expand an @path import, so RTK.md is spliced in.
  agentsMdText =
    if isucon then
      agentsMd
    else
      pkgs.runCommand "grok-AGENTS.md" { } (
        builtins.replaceStrings [ "@python3@" "@splice-rtk@" "@agentsMd@" "@RTK@" ] (map
          (import ../../../../lib/coerce-string.nix)
          [
            (pkgs.python3)
            (./scripts/splice-rtk.py)
            (agentsMd)
            (../rtk/RTK.md)
          ]
        ) (builtins.readFile ./agentsMdText.sh)
      );
  tomlStringList =
    items:
    if items == [ ] then
      "[]"
    else
      let
        quoted = map (item: ''"${item}"'') items;
      in
      "[\n${lib.concatMapStrings (line: "  ${line},\n") (lib.init quoted)}  ${lib.last quoted}\n]";
  # The pager reads this timestamp only from config.toml, so the dismissed privacy banner stays dismissed.
  configToml = pkgs.replaceVars ./config.toml {
    allow = tomlStringList permissions.allow;
    deny = tomlStringList permissions.deny;
  };
  # Grok prefers ~/.grok/skills over ~/.agents/skills and ~/.claude/skills when the skill name matches.
  questionSkills = import (shared + "/skill-questions.nix") {
    inherit pkgs lib isucon;
    questions = ./questions.md;
  };
in
{
  imports = [ (shared + "/agents-skills.nix") ];

  home.packages = [ grok ];

  home.file = {
    ".grok/config.toml".source = configToml;
    ".grok/config/.gitconfig".source = shared + "/.gitconfig";
    ".grok/AGENTS.md".source = agentsMdText;
    ".grok/hooks/llm-agent.json".text = builtins.toJSON { hooks = hooksConfig.hooks; };
  }
  // lib.mapAttrs' (
    path: source: lib.nameValuePair ".grok/skills/${path}" { inherit source; }
  ) questionSkills
  // hooksConfig.scripts;
}
