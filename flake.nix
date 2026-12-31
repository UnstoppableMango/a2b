{
  description = "ux plugins";

  # legacyPackages.lib.upjet needs IFD regardless, via mangopkgs' gomod2nix-based
  # buildGoApplication. Build it with allow-import-from-derivation=true.
  nixConfig = {
    allow-import-from-derivation = false;
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    systems.url = "github:UnstoppableMango/nix-systems";
    flake-parts.url = "github:hercules-ci/flake-parts";

    mangopkgs = {
      url = "github:unmango/pkgs";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
      inputs.flake-parts.follows = "flake-parts";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };

    # openapi2go's own flake packages it; a2b only hosts the builder.
    openapi2go = {
      url = "github:UnstoppableMango/openapi2go";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
      inputs.flake-parts.follows = "flake-parts";
      inputs.treefmt-nix.follows = "treefmt-nix";
      inputs.gomod2nix.follows = "mangopkgs/gomod2nix";
    };

    # docker2nix's own flake packages it. Its a2b input follows this flake
    # itself, since docker2nix only uses a2b to generate its protobuf code.
    docker2nix = {
      url = "github:UnstoppableMango/docker2nix";
      inputs.mangopkgs.follows = "mangopkgs";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
      inputs.flake-parts.follows = "flake-parts";
      inputs.treefmt-nix.follows = "treefmt-nix";
      inputs.gomod2nix.follows = "mangopkgs/gomod2nix";
      inputs.nix2container.follows = "mangopkgs/nix2container";
      inputs.mangonix.follows = "mangonix";
      inputs.a2b.follows = "";
    };

    pulumi2nix = {
      url = "github:UnstoppableMango/pulumi2nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
      inputs.flake-parts.follows = "flake-parts";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };

    # Following pulumi2nix keeps lib.pulumi and the builders behind
    # lib.pulumiPackages on one revision.
    pulumipkgs = {
      url = "github:unmango/pulumipkgs";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
      inputs.flake-parts.follows = "flake-parts";
      inputs.treefmt-nix.follows = "treefmt-nix";
      inputs.pulumi2nix.follows = "pulumi2nix";
    };

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mangonix = {
      url = "github:UnstoppableMango/nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.treefmt-nix.follows = "treefmt-nix";
      inputs.systems.follows = "systems";
    };
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = import inputs.systems;

      imports = with inputs; [
        mangonix.flakeModules.ci
        systems.flakeModule or { }
        treefmt-nix.flakeModule
        ./nix/lib/flake-module.nix
      ];

      # Re-exported so a consumer reaches both through a2b alone.
      flake = {
        overlays.pulumiPackages = inputs.pulumipkgs.overlays.default;
        flakeModules.pulumi = inputs.pulumi2nix.flakeModules.default;
      };

      perSystem =
        { pkgs, ... }:
        {
          devShells.default = pkgs.mkShell {
            packages = with pkgs; [
              git
              gh
              gnumake
              docker
              fluxcd
              nixd
              nixfmt
              nodejs
              pulumi
              tree-sitter
            ];
          };

          treefmt = {
            projectRootFile = "flake.nix";
            programs = {
              nixfmt.enable = true;
              prettier = {
                enable = true;
                excludes = [
                  "**/package-lock.json"
                  ".claude/**"
                  # Inputs whose formatting the unified checks assert on.
                  "nix/lib/unified/checks/fixture*/**"
                ];
              };
            };
          };
        };
    };
}
