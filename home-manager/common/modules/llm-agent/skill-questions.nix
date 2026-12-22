{
  pkgs,
  lib,
  isucon ? false,
  questions,
}:
let
  skills = import ./skills.nix { inherit lib isucon; };
  # Each agent names a different question tool, so the same placeholder is filled from that agent's questions.md.
  questionsText = pkgs.lib.removeSuffix "\n" (builtins.readFile questions);
  substitute = source: pkgs.replaceVars source { questions = questionsText; };
in
{
  "orchestrator/SKILL.md" = substitute skills."orchestrator/SKILL.md";
}
// lib.optionalAttrs (skills ? "review/SKILL.md") {
  "review/SKILL.md" = substitute skills."review/SKILL.md";
}
