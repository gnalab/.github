{
  description = "@description@";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    standard = {
      url = "github:@standard@";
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
      kind = "@kind@";
      public = @public@;

      # github.com/@standard@#mkrepo
    };
}
