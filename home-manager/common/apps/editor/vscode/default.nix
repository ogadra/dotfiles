{ pkgs, lib, ... }:
let
  vscodeUpstream = (import ./gui.nix).targets.${pkgs.stdenv.hostPlatform.system}.package {
    inherit pkgs;
  };
  vscode-with-ime = pkgs.symlinkJoin {
    name = "code";
    pname = "code";
    paths = [ vscodeUpstream ];
    buildInputs = [ pkgs.makeWrapper ];
    postBuild = builtins.readFile ./postBuild.sh;
    inherit (vscodeUpstream) version;
    meta.mainProgram = "code";
  };
  vscodePackage = if pkgs.stdenv.hostPlatform.isLinux then vscode-with-ime else vscodeUpstream;
in
{
  programs = {
    vscode = {
      enable = true;
      package = vscodePackage;
      profiles.default = {
        extensions = with pkgs.vscode-extensions; [
          github.copilot
          golang.go
          mkhl.direnv
          streetsidesoftware.code-spell-checker
        ];
        userSettings = {
          "editor.fontFamily" = "'CodeNewRoman Nerd Font Mono', 'Droid Sans Mono', 'monospace', monospace";
          "editor.fontLigatures" = false;
          "editor.formatOnSave" = true;
          "editor.inlineSuggest.enabled" = true;

          "explorer.confirmDelete" = false;

          "files.autoSave" = "afterDelay";
          "files.exclude"."**/.git" = false;
          "files.insertFinalNewline" = true;

          "update.mode" = "none";
          # This key takes the "on"/"off" enum, and a boolean is silently ignored and leaves auto update on.
          "extensions.autoUpdate" = "off";
          "extensions.autoCheckUpdates" = false;
          # settings.json is a read-only nix store symlink, so VSCode cannot persist a dismissal of the recommendation prompt on its own.
          "extensions.ignoreRecommendations" = true;

          "cSpell.userWords" = [ "ogadra" ];
        };
        keybindings = import ./keybindings.nix { inherit lib pkgs; };
      };
    };
  };
}
