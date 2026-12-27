# What the tests of the standard share.
{
  standard,
  nixpkgs,
  system,
}:
let
  inherit (nixpkgs) lib;
  pkgs = nixpkgs.legacyPackages.${system};
  project = {
    kind = "project";
    holder = "Someone";
    date = "2026-12-27";
  };
in
rec {
  holds =
    name: ok: message: inputs:
    assert lib.assertMsg ok "${name}: ${message}";
    pkgs.runCommand name { inherit inputs; } "touch $out";

  evaluates = value: (builtins.tryEval (builtins.deepSeq value value)).success;

  description = ''Says "hello" to ''${USER} \o/'';

  kinds = lib.mapAttrs (name: arguments: arguments // { inherit name description; }) {
    project-public = project // {
      public = true;
      license = "MIT";
    };
    project-closed = project // {
      public = false;
      license = "all-rights-reserved";
    };
    data-public = {
      kind = "data";
      public = true;
    };
    data-private = {
      kind = "data";
      public = false;
    };
  };

  tree =
    name: files: writeAtBuild:
    pkgs.runCommand name
      {
        nativeBuildInputs = [ pkgs.jq ];
        files = builtins.toJSON files;
        passAsFile = [ "files" ];
      }
      ''
        mkdir "$out"
        jq --raw-output 'keys[]' "$filesPath" | while IFS= read -r path; do
          mkdir -p "$out/$(dirname "$path")"
          jq --join-output --arg path "$path" '.[$path]' "$filesPath" > "$out/$path"
        done
        cd "$out"
        ${writeAtBuild}
      '';

  repo =
    name: files: writeAtBuild:
    let
      flake = import (builtins.toFile "flake.nix" files."flake.nix");
      self = tree name files writeAtBuild;
    in
    {
      inherit files flake self;
      outputs = flake.outputs { inherit self nixpkgs standard; };
    };
}
