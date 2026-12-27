# The rule on releases: VERSION is X.Y.Z and is the first version in CHANGELOG.md; only a section `## Next` may stand above it.
{ rule, project }:
{
  release =
    if project then
      rule "release" [ ] ''
        require_file VERSION
        require_file CHANGELOG.md
        # https://semver.org/#spec-item-2: no leading zeros
        number='(0|[1-9][0-9]*)'
        semver="$number\.$number\.$number"
        version=$(< VERSION)
        [[ $version =~ ^$semver$ ]] || fail "VERSION: \"$version\" is not a version X.Y.Z"

        mapfile -t headings <<< "$(grep '^## ' CHANGELOG.md || true)"
        heading=''${headings[0]}
        if [ "$heading" = "## Next" ]; then
          heading=''${headings[1]-}
        fi
        [ -n "$heading" ] || fail "CHANGELOG.md: no version"
        [[ $heading =~ ^##\ ($semver)\ \([0-9]{4}-[0-9]{2}-[0-9]{2}\)$ ]] ||
          fail "CHANGELOG.md: the first version's heading is \"$heading\", not \"## X.Y.Z (YYYY-MM-DD)\""
        [ "''${BASH_REMATCH[1]}" = "$version" ] ||
          fail "CHANGELOG.md: the first version is ''${BASH_REMATCH[1]}, VERSION is $version"
      ''
    else
      null;
}
