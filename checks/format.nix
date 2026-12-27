# The check `format`: the repo's formatter changes nothing.
{ pkgs, rule }:
formatter:
rule "format" [ pkgs.git ] ''
  # the store is read-only and treefmt only formats what git knows, so it runs in a copy with its own index;
  # a source taken as path: may hold the .git of a clone or a worktree, which would replace that index
  cp -r "$src" "$TMPDIR/repo"
  chmod -R u+w "$TMPDIR/repo"
  cd "$TMPDIR/repo"
  rm -rf .git
  export HOME="$TMPDIR"
  git init --quiet
  git add --all --force
  before=$(git write-tree)

  ${pkgs.lib.getExe formatter}

  git add --all --force
  changed=$(git -c core.quotePath=false diff --cached --name-only --no-renames "$before")
  if [ -n "$changed" ]; then
    echo "Not formatted, run nix fmt:"
    echo "$changed"
    exit 1
  fi
''
