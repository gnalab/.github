# A rule of the standard: a check that runs a script in the repo and fails with the message the script gives to `fail`.
{ pkgs, src }:
name: inputs: script:
pkgs.runCommand name
  {
    nativeBuildInputs = inputs;
    inherit src;
  }
  ''
    fail() {
      echo "$1" >&2
      exit 1
    }
    require_file() {
      [ -f "$1" ] || fail "$1: missing"
    }
    cd "$src"
    ${script}
    touch "$out"
  ''
