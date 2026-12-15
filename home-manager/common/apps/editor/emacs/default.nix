{ pkgs, ... }:
let
  emacsPackage = (import ./gui.nix).targets.${pkgs.stdenv.hostPlatform.system}.package {
    inherit pkgs;
  };
in
{
  programs.emacs = {
    enable = true;
    package = emacsPackage;
    extraPackages =
      epkgs: with epkgs; [
        use-package

        vertico
        marginalia
        orderless
        consult
        embark
        embark-consult

        corfu
        cape

        magit

        terraform-mode

        (treesit-grammars.with-grammars (
          gs: with gs; [
            tree-sitter-go
            tree-sitter-typescript
            tree-sitter-javascript
            tree-sitter-hcl
            tree-sitter-lua
          ]
        ))

        org
        org-modern

        markdown-mode

        dirvish

        doom-themes
        doom-modeline
        nerd-icons

        which-key
        rainbow-delimiters
        super-save
      ];
  };

  xdg.configFile."emacs/init.el".source = ./init.el;

  services.emacs = {
    enable = true;
    defaultEditor = true;
  };

  programs.fish.interactiveShellInit = builtins.readFile ./interactiveShellInit.fish;
}
