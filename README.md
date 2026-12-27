# standard

The files every repo starts with, and a flake check that proves a repo has what it needs.

It lives in the repo `.github` because GitHub takes the texts and forms that all repos of an account
share only from a repo of that name, and one repo holds everything the repos share.

## Install

Add standard as an input of the repo's `flake.nix` and let it make the outputs:

```nix
{
  description = "The forecast for one city";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    standard = {
      url = "github:gnalab/.github";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      standard,
    }:
    standard.lib.mkRepo {
      inherit self;
      kind = "project";
      public = true;
    };
}
```

## Use

`nix flake check` runs the rules below and the repo's own checks. `nix fmt` runs the repo's
formatter, if it names one. `nix build` and `nix run` build and run its package, if it names one.
`nix develop` opens a shell with the repo's tools.

| Check | Applies to | Fails when |
|---|---|---|
| `readme` | every repo | `README.md` is missing |
| `license` | projects | `LICENSE` is missing |
| `release` | projects | `VERSION` isn't `X.Y.Z`, or not the first version in `CHANGELOG.md` |
| `renovate` | every repo | `renovate.json` doesn't name the repo's branch |
| `keys` | every repo | gitleaks finds a key in a file |
| `format` | repos with a formatter | the formatter changes a file |
| `package` | repos with a package | the package doesn't build |

A version is three numbers without leading zeros, as in [SemVer](https://semver.org). In
`CHANGELOG.md` it has the heading `## X.Y.Z (YYYY-MM-DD)`; only a section `## Next` may stand above
the first one. `renovate.json` names the branch as `"baseBranchPatterns": ["dev"]` in a
project and `["main"]` in data; without the line Renovate works on `main`. Each failure names the
file and the problem.

## mkRepo

`standard.lib.mkRepo` takes `self`, `kind` (`"project"` or `"data"`), `public` (`true` or `false`)
and five optional places. Each place is a function of the system, such as `"x86_64-linux"`.

| Place | Returns | Becomes |
|---|---|---|
| `package` | a derivation | `packages.default` and the check `package`; inputs in the dev shell |
| `format` | a program | `nix fmt` and the check `format` |
| `checks` | an attribute set of derivations | checks beside the rules |
| `tools` | a list of packages | packages in the dev shell |
| `env` | an attribute set of strings | environment variables in the dev shell |

The names of the checks in the table above are taken, whether the repo uses them or not. A check of
the same name in `checks` is an error.

`format` has to format every file of the repo in place when it is called without arguments in the
repo's root, and must not need the network. The check `format` runs it in a copy of the repo that is
a git repository with every file added and a writable `HOME`. It fails if the formatter exits with
an error, and if a file changed afterwards, even when the formatter exited with 0. `nixfmt-tree`
from nixpkgs works as it is; another `treefmt.withConfig` works the same way.

For flake-parts, import `standard.flakeModule` and set the same arguments, without `self`, under
`standard`. It sets `systems` to `x86_64-linux` and `aarch64-linux`; a flake can narrow that to one
of them, but can't add another.

```nix
flake-parts.lib.mkFlake { inherit inputs; } {
  imports = [ inputs.standard.flakeModule ];
  standard = {
    kind = "data";
    public = false;
  };
}
```

## The starting files

`standard.lib.files` returns the starting files of a repo, as an attribute set of path and content:

```sh
nix eval --json github:gnalab/.github#lib.files --apply 'files: files {
  kind = "project"; public = true; name = "weather"; description = "The forecast for one city";
  license = "MIT"; holder = "<holder>"; date = "2026-12-27";
}'
```

`license` (`"MIT"` or `"all-rights-reserved"`), `holder` and `date` (`YYYY-MM-DD`) are required for
a project and refused for data. `flake.lock` isn't among the files; the first `nix flake check`
writes it.

## License

MIT, see [LICENSE](LICENSE).
