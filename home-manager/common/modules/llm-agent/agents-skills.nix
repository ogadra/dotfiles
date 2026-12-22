{
  lib,
  isucon ? false,
  ...
}:
let
  skills = import ./skills.nix { inherit lib isucon; };
  # These two keep @questions@, and each agent substitutes its own questions.md into the directory it prefers.
  shared = removeAttrs skills [
    "orchestrator/SKILL.md"
    "review/SKILL.md"
  ];
in
{
  # Codex and Devin both scan ~/.agents/skills, so each imports this module and the module system installs it once
  home.file = lib.mapAttrs' (
    path: source: lib.nameValuePair ".agents/skills/${path}" { inherit source; }
  ) shared;
}
