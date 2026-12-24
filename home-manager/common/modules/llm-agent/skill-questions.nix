{
  pkgs,
  lib,
  isucon ? false,
  questions,
}:
let
  skills = import ./skills.nix { inherit lib isucon; };
  # A skill's @questions@ is the tool name on the first line of questions.md. AGENTS.md still receives the whole file.
  first = lib.head (lib.splitString "\n" (builtins.readFile questions));
  toolName =
    assert lib.hasPrefix "- " first && lib.hasSuffix "ツールで聞く" first;
    lib.removeSuffix "ツールで聞く" (lib.removePrefix "- " first);
  substitute = source: pkgs.replaceVars source { questions = toolName; };
in
{
  "orchestrator/SKILL.md" = substitute skills."orchestrator/SKILL.md";
}
// lib.optionalAttrs (skills ? "review/SKILL.md") {
  "review/SKILL.md" = substitute skills."review/SKILL.md";
}
