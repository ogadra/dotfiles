{
  inputs,
  lib,
  pkgs,
  isucon ? false,
  ...
}:
let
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
        --set CO_AUTHOR "Grok <noreply@x.ai>" \
        ${lib.optionalString (!isucon) "--set HK_PROFILE llm-agent"}
      wrapProgram $out/bin/agent \
        --run 'export GIT_CONFIG_GLOBAL="''${GIT_CONFIG_GLOBAL:-$HOME/.grok/config/.gitconfig}"' \
        --set-default GIT_CONFIG_SYSTEM /dev/null \
        --set CO_AUTHOR "Grok <noreply@x.ai>" \
        ${lib.optionalString (!isucon) "--set HK_PROFILE llm-agent"}
    '';
  };
in
{
  home.packages = [ grok ];

  home.file.".grok/config/.gitconfig".source = ../../modules/llm-agent/.gitconfig;
}
