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
  codex-config = pkgs.writeText "ogadra.config.toml" (builtins.readFile ./ogadra.config.toml);
  codex-config-python = pkgs.python3.withPackages (ps: [ ps.tomlkit ]);
  merge-codex-config = pkgs.writeShellScript "merge-codex-config" ''
    ${codex-config-python}/bin/python - ${codex-config} "$HOME/.codex/ogadra.config.toml" <<'PY'
    import copy
    import os
    import sys
    import tempfile
    from pathlib import Path

    import tomlkit

    managed_path, config_path = map(Path, sys.argv[1:])
    config = tomlkit.parse(managed_path.read_text())
    if config_path.exists():
        projects = tomlkit.parse(config_path.read_text()).get("projects")
        if projects is not None:
            config["projects"] = copy.deepcopy(projects)

    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=config_path.parent, delete=False) as output:
        output.write(tomlkit.dumps(config))
    os.replace(output.name, config_path)
    PY
  '';
  codex-wrapper = pkgs.writeShellScriptBin "codex" ''
    set -euo pipefail

    export PATH="${
      lib.makeBinPath [
        pkgs.bash
        pkgs.git
        pkgs.jq
        pkgs.mpv
        inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.ccusage
      ]
    }:$PATH"
    export GIT_CONFIG_GLOBAL="''${GIT_CONFIG_GLOBAL:-$HOME/.codex/config/.gitconfig}"
    export GIT_CONFIG_SYSTEM="''${GIT_CONFIG_SYSTEM:-/dev/null}"
    export CO_AUTHOR="Codex <199175422+chatgpt-codex-connector[bot]@users.noreply.github.com>"
    ${lib.optionalString (!isucon) "export HK_PROFILE=llm-agent"}

    case "''${1-}" in
      ""|exec|e|review|resume|archive|unarchive|fork|sandbox)
        exec ${codex-unwrapped}/bin/codex --profile ogadra "$@"
        ;;
      mcp)
        exec ${codex-unwrapped}/bin/codex --profile ogadra "$@"
        ;;
      debug)
        if [ "''${2-}" = "prompt-input" ]; then
          exec ${codex-unwrapped}/bin/codex --profile ogadra "$@"
        fi
        exec ${codex-unwrapped}/bin/codex "$@"
        ;;
      *)
        exec ${codex-unwrapped}/bin/codex "$@"
        ;;
    esac
  '';
  # Codex applies updatedInput only alongside permissionDecision allow, which rtk's hook output leaves out
  rtk-hook = pkgs.writeShellScript "codex-rtk-hook" ''
    ${pkgs.bash}/bin/bash ${shared + "/scripts/rtk-hook.sh"} \
      | ${pkgs.jq}/bin/jq -c 'if .hookSpecificOutput.updatedInput then .hookSpecificOutput.permissionDecision = "allow" else . end'
  '';
  block-herdr-workspace-hook = pkgs.writeShellScript "codex-block-herdr-workspace-hook" ''
    ${pkgs.jq}/bin/jq -r '.tool_input.command // ""' \
      | ${pkgs.bash}/bin/bash ${shared + "/scripts/block-herdr-workspace.sh"}
  '';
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
  };

  home.activation = {
    writeCodexConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      ${merge-codex-config}
    '';
    enableCodexRemoteControl = lib.hm.dag.entryAfter [ "writeCodexConfig" ] ''
      ${codex}/bin/codex app-server daemon enable-remote-control >/dev/null
    '';
  };
}
