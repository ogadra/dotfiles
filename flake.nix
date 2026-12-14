{
  description = "ogadra's Nix Configuration";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nixpkgs-discord = {
      url = "github:NixOS/nixpkgs/81aaf405385a4a2b475fa9983647adf5e057f87b";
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

      packages = forAllSystems (
        system:
        let
          discordPkgs = import inputs.nixpkgs-discord {
            inherit system;
            config.allowUnfree = true;
          };
        in
        nixpkgs.lib.optionalAttrs discordPkgs.stdenv.hostPlatform.isLinux {
          discord = discordPkgs.discord;
        }
      );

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
