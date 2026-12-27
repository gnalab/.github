# `lib.files`: the starting files of a new repo of one kind, as an attribute set of path and content.
{ lib }:
let
  messages = import ./messages.nix { inherit lib; };
  kinds = import ./kinds.nix;
  template = ../template;

  address = "gnalab/.github";
  firstVersion = "0.1.0";

  licenses = map (lib.removePrefix "LICENSE.") (
    lib.filter (lib.hasPrefix "LICENSE.") (lib.attrNames (builtins.readDir template))
  );

  # escapeNixString adds the quotes that template/ already has around each placeholder.
  escapers = {
    nix = value: lib.removeSuffix "\"" (lib.removePrefix "\"" (lib.strings.escapeNixString value));
  };

  projectOnly = [
    "license"
    "holder"
    "date"
  ];
in
{
  kind,
  public,
  name,
  description,
  license ? null,
  holder ? null,
  date ? null,
}@arguments:
let
  project = kind == "project";
  given = lib.filter (argument: arguments ? ${argument}) projectOnly;

  entries = [
    {
      path = "README.md";
      source = "README.${kind}.md";
    }
    {
      path = "LICENSE";
      source = "LICENSE.${license}";
      when = project;
    }
    {
      path = "VERSION";
      when = project;
    }
    {
      path = "CHANGELOG.md";
      when = project;
    }
    { path = "flake.nix"; }
    { path = ".envrc"; }
    { path = ".editorconfig"; }
    { path = ".gitignore"; }
    { path = "renovate.json"; }
    { path = ".forgejo/workflows/ci.yml"; }
    {
      path = ".forgejo/workflows/release.yml";
      when = project && !public;
    }
    {
      path = ".github/workflows/ci.yml";
      when = public;
    }
    {
      path = ".github/workflows/release.yml";
      when = project && public;
    }
  ];

  values = {
    inherit name description kind;
    public = lib.boolToString public;
    inherit (kinds.${kind}) branch;
    standard = address;
    standard_version = lib.fileContents ../VERSION;
    version = firstVersion;
  }
  // lib.optionalAttrs project {
    inherit holder date;
    year = lib.substring 0 4 date;
  };

  fill =
    path: text:
    let
      escape = escapers.${lib.last (lib.splitString "." (baseNameOf path))} or lib.id;
      names = lib.attrNames values;
    in
    lib.replaceStrings (map (name: "@${name}@") names) (map (name: escape values.${name}) names) text;
in
assert import ./arguments.nix { inherit lib; } "lib.files" { inherit kind public; };
assert lib.assertMsg (project || given == [ ]) (messages.dataTakes given);
assert lib.assertMsg (!project || given == projectOnly) (
  messages.projectNeeds (lib.subtractLists given projectOnly) licenses
);
assert lib.assertMsg (!project || lib.elem license licenses) (messages.license licenses);
assert lib.assertMsg (!project || builtins.match "[0-9]{4}-[0-9]{2}-[0-9]{2}" date != null) (
  messages.date date
);
lib.listToAttrs (
  map (entry: {
    name = entry.path;
    value = fill entry.path (builtins.readFile (template + "/${entry.source or entry.path}"));
  }) (lib.filter (entry: entry.when or true) entries)
)
