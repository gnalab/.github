# The check of `kind` and `public` that mkRepo and lib.files share; the caller's name starts each message.
{ lib }:
let
  messages = import ./messages.nix { inherit lib; };
  kinds = lib.attrNames (import ./kinds.nix);
in
caller:
{ kind, public }:
assert lib.assertMsg (lib.elem kind kinds) (messages.kind caller kinds);
assert lib.assertMsg (lib.isBool public) (messages.public caller);
true
