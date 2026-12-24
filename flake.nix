{
  description = "My NixOS config";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    # Only for the AI tools (opencode, claude-code, codex, t3code, ...) plus
    # vscode and yt-dlp, so `nix flake update nixpkgs-unstable` updates just
    # those. Everything else stays on stable `nixpkgs`.
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    host-dashboard.url = "github:sadneo/host-dashboard";
    # The LibreWolf rice. See docs/features/librewolf.md.
    firefox-rice = {
      url = "github:sadneo/firefox-rice";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    agenix.url = "github:yaxitech/ragenix";
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      nixpkgs,
      nixpkgs-unstable,
      home-manager,
      agenix,
      nix-index-database,
      ...
    }:
    let
      inherit (nixpkgs) lib;
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      pkgs-unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };

      # Every machine has src/machines/<name>/{os,home}.nix and an entry here.
      machines = import ./src/machines/registry.nix;
      specialArgs = { inherit inputs pkgs-unstable machines; };

      mkOs =
        name:
        lib.nixosSystem {
          inherit system pkgs specialArgs;
          modules = [
            ./src/machines/${name}/os.nix
            agenix.nixosModules.default
            nix-index-database.nixosModules.nix-index
          ];
        };

      mkHome =
        name:
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = specialArgs // {
            host = name;
          };
          modules = [ ./src/machines/${name}/home.nix ];
        };
    in
    {
      nixosConfigurations = lib.mapAttrs (name: _: mkOs name) machines;
      homeConfigurations = lib.mapAttrs' (
        name: _: lib.nameValuePair "aidan@${name}" (mkHome name)
      ) machines;

      # `nix fmt` formats every Nix file.
      formatter.${system} = pkgs.nixfmt-tree;

      # `nix flake check` (or `nix build .#checks.x86_64-linux.lint`).
      # Tripwires and probes: checks/default.nix.
      checks.${system} =
        import ./checks {
          inherit lib pkgs;
          inherit (inputs) self;
        }
        // {
          lint =
            pkgs.runCommand "lint"
              {
                nativeBuildInputs = with pkgs; [
                  nixfmt
                  statix
                  deadnix
                ];
              }
              ''
                cd ${./.}
                nixfmt --check $(find . -name '*.nix')
                statix check .
                deadnix --fail .
                touch $out
              '';
        };
    };
}
