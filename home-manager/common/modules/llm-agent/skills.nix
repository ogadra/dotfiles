{
  lib,
  isucon ? false,
}:
let
  orchestrator = builtins.readFile ./skills/orchestrator/SKILL.md;
  noPrPointer = "\n\nユーザーがPRを作らないよう指示したタスクでは、親とワーカーは末尾の「PRを作らないタスク」に従う。";
  orchestratorParts = lib.splitString "\n## PRを作らないタスク\n" orchestrator;
  # ISUCON lanes always open a PR, so its build cuts the no-PR parts out of the one skill file instead of keeping a second copy that would drift
  isuconOrchestrator =
    assert lib.hasInfix noPrPointer orchestrator;
    assert builtins.length orchestratorParts == 2;
    builtins.toFile "SKILL.md" (
      lib.replaceStrings [ noPrPointer ] [ "" ] (builtins.head orchestratorParts)
    );
  readableWriting =
    lib.listToAttrs (
      map (
        file:
        lib.nameValuePair "readable-writing/${lib.removePrefix "./" (lib.path.removePrefix ./skills/readable-writing file)}" file
      ) (lib.filesystem.listFilesRecursive ./skills/readable-writing)
    )
    // {
      "readable-writing/scripts/detect-lang.pl" = ./scripts/detect-lang.pl;
    };
in
{
  "absolute-rules/SKILL.md" = ./skills/absolute-rules/SKILL.md;
  "orchestrator/SKILL.md" = if isucon then isuconOrchestrator else ./skills/orchestrator/SKILL.md;
  "ponytail" = ./skills/ponytail;
}
// lib.optionalAttrs (!isucon) {
  "cascade-merge/SKILL.md" = ./skills/cascade-merge/SKILL.md;
  "grill-me" = ./skills/grill-me;
  "import-skill/SKILL.md" = ./skills/import-skill/SKILL.md;
  "merge/SKILL.md" = ./skills/merge/SKILL.md;
  "pr-create/SKILL.md" = ./skills/pr-create/SKILL.md;
  "review/SKILL.md" = ./skills/review/SKILL.md;
  "review/policies/absolute-rules.md" = ./skills/review/policies/absolute-rules.md;
  "review/policies/ai-antipattern.md" = ./skills/review/policies/ai-antipattern.md;
  "review/policies/architecture.md" = ./skills/review/policies/architecture.md;
  "review/policies/code-quality.md" = ./skills/review/policies/code-quality.md;
  "review/policies/security.md" = ./skills/review/policies/security.md;
  "review/policies/stop-slop.md" = ./skills/review/policies/stop-slop.md;
  "review/policies/testing.md" = ./skills/review/policies/testing.md;
  "review/policies/version.md" = ./skills/review/policies/version.md;
  "terraform/SKILL.md" = ./skills/terraform/SKILL.md;
  "version/SKILL.md" = ./skills/version/SKILL.md;
}
// lib.optionalAttrs (!isucon) readableWriting
