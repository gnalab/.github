# The rules on files: README.md in every repo, LICENSE in a project, and a renovate.json that names the kind's branch.
{
  pkgs,
  rule,
  project,
  branch,
}:
let
  branches = builtins.toJSON [ branch ];
in
{
  readme = rule "readme" [ ] ''
    require_file README.md
  '';

  license =
    if project then
      rule "license" [ ] ''
        require_file LICENSE
      ''
    else
      null;

  # Without baseBranchPatterns Renovate works on the default branch, main.
  renovate = rule "renovate" [ pkgs.jq ] ''
    require_file renovate.json
    found=$(jq --compact-output .baseBranchPatterns renovate.json) || fail "renovate.json: not a JSON object"
    [ "$found" = ${pkgs.lib.escapeShellArg branches} ] ||
      fail "renovate.json: baseBranchPatterns is $found, it has to be "${pkgs.lib.escapeShellArg branches}
  '';
}
