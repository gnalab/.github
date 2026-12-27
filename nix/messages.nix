# The errors that the standard's functions stop with, so that tests compare the same text.
{ lib }:
let
  list = lib.concatStringsSep ", ";
  licenses = available: "license is one of: ${list available}";
in
{
  kind = caller: available: "${caller}: kind is one of: ${list available}";
  public = caller: "${caller}: public is true or false";
  clash =
    names: "mkRepo: rename these checks, the standard has checks of the same name: ${list names}";
  license = available: "lib.files: ${licenses available}";
  projectNeeds =
    missing: available:
    "lib.files: a project needs ${list missing}"
    + lib.optionalString (lib.elem "license" missing) "; ${licenses available}";
  dataTakes = given: "lib.files: data takes no ${list given}";
  date = date: "lib.files: date is YYYY-MM-DD, not ${date}";
}
