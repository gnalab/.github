# One broken repo per rule, each the public project with one change: its rule fails with its own message, its other checks pass.
{
  standard,
  nixpkgs,
}:
system:
let
  inherit (nixpkgs) lib;
  pkgs = nixpkgs.legacyPackages.${system};
  inherit (import ./lib.nix { inherit standard nixpkgs system; }) kinds repo;

  files = standard.lib.files kinds.project-public;

  broken = {
    readme = {
      rule = "readme";
      files = removeAttrs files [ "README.md" ];
      message = "README.md: missing";
    };
    license = {
      rule = "license";
      files = removeAttrs files [ "LICENSE" ];
      message = "LICENSE: missing";
    };
    version = {
      rule = "release";
      files = files // {
        VERSION = "0.1.01\n";
      };
      message = ''VERSION: "0.1.01" is not a version X.Y.Z'';
    };
    changelog = {
      rule = "release";
      files = files // {
        VERSION = "0.2.0\n";
      };
      message = "CHANGELOG.md: the first version is 0.1.0, VERSION is 0.2.0";
    };
    renovate = {
      rule = "renovate";
      files = files // {
        "renovate.json" = lib.replaceStrings [ ''["dev"]'' ] [ ''["main"]'' ] files."renovate.json";
      };
      message = ''renovate.json: baseBranchPatterns is ["main"], it has to be ["dev"]'';
    };
    # The key is put together at build time, so that no file in git holds one.
    keys = {
      rule = "keys";
      inherit files;
      writeAtBuild = ''
        printf 'aws_access_key_id = AKIA%s\n' "$(echo t4nhqw7zk2rmx5vb | tr a-z A-Z)" > credentials
      '';
      message = "credentials: a leaked key, aws-access-token";
    };
    # A formatter, named on the same line as `public`, which nixfmt splits.
    format = {
      rule = "format";
      files = files // {
        "flake.nix" =
          lib.replaceStrings
            [ "public = true;" ]
            [ "public = true; format = system: nixpkgs.legacyPackages.\${system}.nixfmt-tree;" ]
            files."flake.nix";
      };
      message = "Not formatted, run nix fmt:\nflake.nix";
    };
  };

  brokenCheck =
    name: change:
    let
      checks = (repo "broken-${name}" change.files (change.writeAtBuild or "")).outputs.checks.${system};
    in
    assert lib.assertMsg (
      checks ? ${change.rule}
    ) "broken-${name}: the repo has no check ${change.rule}";
    pkgs.runCommand "broken-${name}" {
      inputs = lib.attrValues (removeAttrs checks [ change.rule ]) ++ [
        (pkgs.testers.testBuildFailure' {
          drv = checks.${change.rule};
          expectedBuilderLogEntries = [ change.message ];
        })
      ];
    } "touch $out";
in
lib.mapAttrs' (name: change: lib.nameValuePair "broken-${name}" (brokenCheck name change)) broken
