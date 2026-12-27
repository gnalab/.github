# The rule on keys: gitleaks finds none in the repo's files.
{ pkgs, rule }:
{
  keys = rule "keys" [ pkgs.gitleaks pkgs.jq ] ''
    report="$TMPDIR/keys.json"
    if ! gitleaks dir --no-banner --no-color --redact --verbose --report-format json --report-path "$report" .; then
      fail "$(jq --raw-output '.[] | "\(.File): a leaked key, \(.RuleID)"' "$report")"
    fi
  '';
}
