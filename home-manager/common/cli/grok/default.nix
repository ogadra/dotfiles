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
  grok-unwrapped = inputs.llm-agents.packages.${system}.grok;
  grok = pkgs.symlinkJoin {
    name = "grok-wrapped";
    paths = [ grok-unwrapped ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/grok \
        --run 'export GIT_CONFIG_GLOBAL="''${GIT_CONFIG_GLOBAL:-$HOME/.grok/config/.gitconfig}"' \
        --set-default GIT_CONFIG_SYSTEM /dev/null \
        --set CO_AUTHOR "Grok <304785771+grokkybara[bot]@users.noreply.github.com>" \
        ${lib.optionalString (!isucon) "--set HK_PROFILE llm-agent"}
      wrapProgram $out/bin/agent \
        --run 'export GIT_CONFIG_GLOBAL="''${GIT_CONFIG_GLOBAL:-$HOME/.grok/config/.gitconfig}"' \
        --set-default GIT_CONFIG_SYSTEM /dev/null \
        --set CO_AUTHOR "Grok <304785771+grokkybara[bot]@users.noreply.github.com>" \
        ${lib.optionalString (!isucon) "--set HK_PROFILE llm-agent"}
    '';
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
      pkgs.runCommand "grok-AGENTS.md" { } ''
        ${pkgs.python3}/bin/python ${./scripts/splice-rtk.py} \
          ${agentsMd} ${../rtk/RTK.md} "$out"
      '';
  tomlStringList =
    items:
    if items == [ ] then
      "[]"
    else
      let
        quoted = map (item: ''"${item}"'') items;
      in
      "[\n${lib.concatMapStrings (line: "  ${line},\n") (lib.init quoted)}  ${lib.last quoted}\n]";
  # The pager reads this timestamp only from this file, so the dismissed privacy banner stays dismissed.
  configToml = pkgs.writeText "grok-config.toml" ''
    [marketplace]
    default_skills_installs_purged = true
    official_marketplace_auto_installed = true

    [[marketplace.sources]]
    name = "xAI Official"
    git = "https://github.com/xai-org/plugin-marketplace.git"

    [ui]
    permission_mode = "always-approve"
    theme = "terminal"

    [permission]
    allow = ${tomlStringList permissions.allow}
    deny = ${tomlStringList permissions.deny}

    [features]
    terminal_theme = true
    telemetry = false

    [telemetry]
    trace_upload = false

    [diagnostics]
    error_reporting = false

    [memory_v2]
    enabled = false

    [compat.claude]
    agents = false
    hooks = false

    [privacy]
    privacy_banner_acked = "2026-12-11T03:13:33Z"
  '';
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
  // hooksConfig.scripts;
}
