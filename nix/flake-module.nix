# `flakeModule`: `lib.mkRepo` for flake-parts; `standard.*` takes mkRepo's arguments without `self`.
{ mkRepo, systems }:
{
  lib,
  config,
  self,
  ...
}:
let
  inherit (lib) mkOption types;
  cfg = config.standard;
  repo = mkRepo {
    inherit self;
    inherit (cfg)
      kind
      public
      package
      format
      checks
      tools
      env
      ;
  };
  place =
    type: description:
    mkOption {
      type = types.nullOr (types.functionTo type);
      default = null;
      description = "${description}, as a function of the system.";
    };
in
{
  options.standard = {
    kind = mkOption {
      type = types.enum (lib.attrNames (import ./kinds.nix));
      description = "What the repo is: a project, or data.";
    };
    public = mkOption {
      type = types.bool;
      description = "Whether the repo is public.";
    };
    package = place types.package "The project's build, checked as `package` and offered as `packages.default`";
    format = place types.package "A program that formats the whole folder when called without arguments";
    checks = place (types.lazyAttrsOf types.package) "The project's own checks";
    tools = place (types.listOf types.package) "Packages in the dev shell";
    env = place (types.attrsOf types.str) "Environment variables in the dev shell";
  };

  config = {
    # A default, so that a repo's own list replaces it instead of being merged into it
    systems = lib.mkDefault systems;
    perSystem =
      { system, ... }:
      {
        checks = repo.checks.${system};
        devShells = repo.devShells.${system};
        formatter = lib.mkIf (cfg.format != null) repo.formatter.${system};
        packages = lib.mkIf (cfg.package != null) repo.packages.${system};
      };
  };
}
