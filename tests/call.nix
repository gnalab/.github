# Tests of `lib.mkRepo` and `flakeModule` themselves; each is decided at evaluation and its build is empty.
{
  standard,
  nixpkgs,
  flake-parts,
}:
system:
let
  inherit (nixpkgs) lib;
  pkgs = nixpkgs.legacyPackages.${system};
  messages = import ../nix/messages.nix { inherit lib; };
  inherit (import ./lib.nix { inherit standard nixpkgs system; }) holds evaluates;

  self.outPath = ./.;

  places = {
    kind = "project";
    public = true;
    package = _: pkgs.hello;
    format = _: pkgs.nixfmt-tree;
    checks = _: { unit = pkgs.emptyFile; };
    tools = _: [ pkgs.jq ];
    env = _: { STANDARD_TEST = "set"; };
  };

  viaFlakeModule =
    arguments: module:
    flake-parts.lib.mkFlake { inputs.self = self; } (
      {
        imports = [ standard.flakeModule ];
        standard = arguments;
      }
      // module
    );

  hasPlaces =
    repo:
    let
      shell = repo.devShells.${system}.default;
    in
    lib.attrNames repo.checks.${system} == [
      "format"
      "keys"
      "license"
      "package"
      "readme"
      "release"
      "renovate"
      "unit"
    ]
    && repo ? formatter.${system}
    && repo.packages.${system}.default.drvPath or null == pkgs.hello.drvPath
    && lib.any (input: input.drvPath == pkgs.jq.drvPath) shell.nativeBuildInputs
    && shell.STANDARD_TEST or null == "set";

  clashing = standard.lib.mkRepo (
    places
    // {
      inherit self;
      checks = _: {
        unit = pkgs.emptyFile;
        format = pkgs.emptyFile;
      };
    }
  );

  data = {
    kind = "data";
    public = false;
  };
in
{
  call-places = holds "call-places" (
    hasPlaces (standard.lib.mkRepo (places // { inherit self; }))
    && hasPlaces (viaFlakeModule places { })
  ) "a place doesn't reach the checks, the formatter, the package or the dev shell" [ ];

  call-clash = holds "call-clash" (
    !evaluates (lib.attrNames clashing.checks.${system})
    && evaluates (lib.attrNames (standard.lib.mkRepo (places // { inherit self; })).checks.${system})
    &&
      messages.clash [ "format" ]
      == "mkRepo: rename these checks, the standard has checks of the same name: format"
  ) "a project check named like a check of the standard isn't refused with its message" [ ];

  call-systems = holds "call-systems" (
    lib.attrNames (viaFlakeModule data { systems = [ "x86_64-linux" ]; }).checks == [ "x86_64-linux" ]
    && lib.length (lib.attrNames (viaFlakeModule data { }).checks) == 2
  ) "a repo's own systems don't replace the standard's" [ ];
}
