{
  pkgs,
  lib,
  inputs,
  isucon ? false,
  ...
}:
let
  shared = ../../modules/llm-agent;

  devinManifest = lib.importJSON ./manifest.json;
  devin-cli-unwrapped = pkgs.devin-cli.overrideAttrs {
    inherit (devinManifest) version;
    src = pkgs.fetchurl {
      inherit (devinManifest.platforms.${pkgs.stdenv.hostPlatform.system}) url sha256;
    };
  };

  devin-cli = pkgs.symlinkJoin {
    name = "devin-cli-wrapped";
    paths = [ devin-cli-unwrapped ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = builtins.replaceStrings [ "@permissionMode@" "@hkProfile@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (if isucon then "dangerous" else "smart")
        (lib.optionalString (!isucon) "--set HK_PROFILE llm-agent")
      ]
    ) (builtins.readFile ./postBuild.sh);
  };

  hooksConfig = import ./hooks.nix { inherit pkgs inputs isucon; };

  # Reading ~/.claude would add Claude Code's question rules beside Devin's, so the rules come from ~/.config/devin and the skills from ~/.agents/skills
  mergedConfig = (pkgs.formats.json { }).generate "devin-config-fragment.json" {
    hooks = hooksConfig.hooks;
    permissions = import ./permissions.nix { inherit isucon; };
    skip_workspace_trust = isucon;
    deny_replace = isucon;
    read_config_from.claude = false;
  };
in
{
  imports = [ (shared + "/agents-skills.nix") ];

  home.packages = [ devin-cli ];

  home.file = {
    ".config/devin/config/.gitconfig".source = shared + "/.gitconfig";
    ".config/devin/AGENTS.md".source = import (shared + "/agents-md.nix") {
      inherit pkgs isucon;
      questions = ./questions.md;
    };
  }
  // lib.optionalAttrs (!isucon) {
    ".config/devin/RTK.md".source = ../rtk/RTK.md;
  }
  // hooksConfig.scripts;

  # devin itself rewrites config.json (model, org), so merge the managed keys instead of replacing the file
  home.activation.mergeDevinConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@jq@" "@mergedConfig@" ] (map (import ../../../../lib/coerce-string.nix)
      [
        (pkgs.jq)
        (mergedConfig)
      ]
    ) (builtins.readFile ./mergeDevinConfig.sh)
  );
}
