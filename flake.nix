{
  description = "ogadra's Nix Configuration";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nixpkgs-discord = {
      url = "github:NixOS/nixpkgs/f816e282f9f316cfd67b1f9b94caca4a98b02ae2";
    };
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    xremap = {
      url = "github:xremap/nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
    };
    grok-build = {
      url = "github:xai-org/grok-build/2bdd1d6a6369de0e8c68132ea4539e9abd9e14a8";
      flake = false;
    };
    # v1.12.0 was released 2026-12-25, under 3 days ago, and ships the semver ReDoS fix GHSA-rfgr-cjwv-66j6
    pi = {
      url = "github:earendil-works/pi/145f6b3a1f9239e82e587ad60a17290227ae1b55";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.nixpkgs-darwin-x64.follows = "nixpkgs";
    };
    nix-takt = {
      url = "github:ogadra/nix-takt";
    };
    wezterm = {
      url = "github:wez/wezterm?dir=nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    pyproject-nix = {
      url = "github:pyproject-nix/pyproject.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    uv2nix = {
      url = "github:pyproject-nix/uv2nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.pyproject-nix.follows = "pyproject-nix";
    };
    pyproject-build-systems = {
      url = "github:pyproject-nix/build-system-pkgs";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.pyproject-nix.follows = "pyproject-nix";
      inputs.uv2nix.follows = "uv2nix";
    };
    disko = {
      url = "github:nix-community/disko/de5708739256238fb912c62f03988815db89ec9a";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ogadra-keys = {
      type = "file";
      url = "https://github.com/ogadra.keys";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
      ...
    }@inputs:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;

      mkNixLib =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        import ./lib {
          inherit (nixpkgs) lib;
          inherit pkgs;
        };

      nixosSystemArgs =
        {
          system,
          profile,
          username,
          isucon ? false,
        }:
        import ./nixos {
          inherit
            inputs
            profile
            system
            username
            isucon
            ;
        };

      darwinSystemArgs =
        {
          system,
          profile,
          username,
        }:
        import ./darwin {
          inherit
            inputs
            profile
            system
            username
            ;
          nixLib = mkNixLib system;
        };

      inherit (nixpkgs.lib) nixosSystem;
      inherit (nix-darwin.lib) darwinSystem;
    in
    {
      nixosConfigurations = {
        bisharp = nixosSystem (nixosSystemArgs {
          system = "x86_64-linux";
          profile = "bisharp";
          username = "ogadra";
        });
        bisharp-isucon = nixosSystem (nixosSystemArgs {
          system = "x86_64-linux";
          profile = "bisharp";
          username = "ogadra";
          isucon = true;
        });
        xurkitree = nixosSystem (nixosSystemArgs {
          system = "x86_64-linux";
          profile = "xurkitree";
          username = "ogadra";
        });
        xurkitree-isucon = nixosSystem (nixosSystemArgs {
          system = "x86_64-linux";
          profile = "xurkitree";
          username = "ogadra";
          isucon = true;
        });
        umbreon = nixosSystem (nixosSystemArgs {
          system = "x86_64-linux";
          profile = "umbreon";
          username = "ogadra";
        });
      };

      darwinConfigurations = {
        stakataka = darwinSystem (darwinSystemArgs {
          system = "aarch64-darwin";
          profile = "stakataka";
          username = "ogadra";
        });
        wormadam = darwinSystem (darwinSystemArgs {
          system = "aarch64-darwin";
          profile = "wormadam";
          username = "ogadra";
        });
      };

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              ast-grep
              gitleaks
              mypy
              ruff
              uv
            ];
          };
        }
      );
    };
}
