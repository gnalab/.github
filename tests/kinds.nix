# The four kinds from `lib.files`: exactly the files of each kind, filled in, formatted, and passing the checks of their own flake.
{
  standard,
  nixpkgs,
}:
system:
let
  inherit (nixpkgs) lib;
  inherit (import ./lib.nix { inherit standard nixpkgs system; })
    holds
    description
    kinds
    repo
    ;

  everyKind = [
    ".editorconfig"
    ".envrc"
    ".forgejo/workflows/ci.yml"
    ".gitignore"
    "README.md"
    "flake.nix"
    "renovate.json"
  ];
  everyProject = [
    "CHANGELOG.md"
    "LICENSE"
    "VERSION"
  ];

  # without flake.lock, which the first nix flake check writes
  expected = {
    project-public =
      everyKind
      ++ everyProject
      ++ [
        ".github/workflows/ci.yml"
        ".github/workflows/release.yml"
      ];
    project-closed = everyKind ++ everyProject ++ [ ".forgejo/workflows/release.yml" ];
    data-public = everyKind ++ [ ".github/workflows/ci.yml" ];
    data-private = everyKind;
  };

  repos = lib.mapAttrs (name: arguments: repo name (standard.lib.files arguments) "") kinds;

  formatChecksWithNixfmt = lib.mapAttrsToList (
    name: repo:
    (standard.lib.mkRepo {
      inherit (repo) self;
      inherit (kinds.${name}) kind public;
      format = _: nixpkgs.legacyPackages.${system}.nixfmt-tree;
    }).checks.${system}.format
  ) repos;

  sorted = lib.sort lib.lessThan;
  hasNoPlaceholder = text: lib.length (builtins.split "@[a-z_]+@" text) == 1;

  complete =
    name: repo:
    sorted (lib.attrNames repo.files) == sorted expected.${name}
    && lib.all hasNoPlaceholder (lib.attrValues repo.files)
    && repo.flake.description == description
    && repo.flake.inputs.standard.inputs.nixpkgs.follows or null == "nixpkgs";
in
{
  kinds =
    holds "kinds" (lib.all lib.id (lib.mapAttrsToList complete repos))
      "a kind has other files than its list, keeps a placeholder, changes its description or brings a second nixpkgs"
      (
        lib.concatMap (repo: lib.attrValues repo.outputs.checks.${system}) (lib.attrValues repos)
        ++ map (repo: repo.outputs.devShells.${system}.default) (lib.attrValues repos)
        ++ formatChecksWithNixfmt
      );
}
