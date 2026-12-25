{ pkgs, docker2nix }:
let
  cli = pkgs.callPackage ../cli.nix { };
  callPackage = pkgs.lib.callPackageWith (pkgs // { inherit cli docker2nix; });
in
{
  generate = callPackage ./generate.nix { };
}
