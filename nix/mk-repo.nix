# `lib.mkRepo`: the one call in every repo's flake.nix; the project's five places, and the checks of the standard.
{ nixpkgs, systems }:
{
  self,
  kind,
  public,
  package ? null,
  format ? null,
  checks ? null,
  tools ? null,
  env ? null,
}:
let
  inherit (nixpkgs) lib;
  messages = import ./messages.nix { inherit lib; };
  kinds = import ./kinds.nix;

  forAllSystems = f: lib.genAttrs systems (system: f system nixpkgs.legacyPackages.${system});
  orEmpty =
    place: empty: system:
    if place == null then empty else place system;

  # Every name is reserved, used or not; null where the repo has nothing to check.
  standardChecks =
    system: pkgs:
    let
      rule = import ../checks/rule.nix {
        inherit pkgs;
        src = self;
      };
      project = kind == "project";
      inherit (kinds.${kind}) branch;
    in
    {
      package = orEmpty package null system;
      format =
        if format == null then null else import ../checks/format.nix { inherit pkgs rule; } (format system);
    }
    // import ../checks/files.nix {
      inherit
        pkgs
        rule
        project
        branch
        ;
    }
    // import ../checks/release.nix { inherit rule project; }
    // import ../checks/keys.nix { inherit pkgs rule; };

  checksOf =
    system: pkgs:
    let
      standard = standardChecks system pkgs;
      project = orEmpty checks { } system;
      clash = lib.attrNames (lib.intersectAttrs standard project);
    in
    if clash != [ ] then
      throw (messages.clash clash)
    else
      project // lib.filterAttrs (_: check: check != null) standard;
in
assert import ./arguments.nix { inherit lib; } "mkRepo" { inherit kind public; };
{
  checks = forAllSystems checksOf;

  devShells = forAllSystems (
    system: pkgs: {
      default = pkgs.mkShell {
        inputsFrom = lib.optional (package != null) (package system);
        packages = orEmpty tools [ ] system;
        env = orEmpty env { } system;
      };
    }
  );
}
// lib.optionalAttrs (format != null) {
  formatter = forAllSystems (system: _: format system);
}
// lib.optionalAttrs (package != null) {
  packages = forAllSystems (system: _: { default = package system; });
}
