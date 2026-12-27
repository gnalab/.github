{
  description = "What every repo contains, and a check that proves it";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-parts,
    }:
    let
      inherit (nixpkgs) lib;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      mkRepo = import ./nix/mk-repo.nix { inherit nixpkgs systems; };
    in
    mkRepo {
      inherit self;
      kind = "project";
      public = true;

      # template/ holds placeholders, so it isn't Nix
      format =
        system:
        nixpkgs.legacyPackages.${system}.nixfmt-tree.override { settings.excludes = [ "template/*" ]; };

      checks =
        system:
        import ./tests/call.nix {
          standard = self;
          inherit nixpkgs flake-parts;
        } system
        // import ./tests/kinds.nix {
          standard = self;
          inherit nixpkgs;
        } system
        // import ./tests/broken.nix {
          standard = self;
          inherit nixpkgs;
        } system;
    }
    // {
      lib = {
        inherit mkRepo;
        files = import ./nix/files.nix { inherit lib; };
      };
      flakeModule = import ./nix/flake-module.nix { inherit mkRepo systems; };
    };
}
