# Flake checks besides lint: tripwires and probes. See "Checks" in
# docs/regulus.md for the scope of these checks.
{
  lib,
  pkgs,
  self,
}:

let
  oses = lib.mapAttrs (_: os: os.config) self.nixosConfigurations;
  homes = lib.mapAttrs' (
    name: home: lib.nameValuePair (lib.removePrefix "aidan@" name) home.config
  ) self.homeConfigurations;
  inherit (oses) babel;
in
{
  tripwires = import ./tripwires.nix { inherit lib pkgs babel; };
}
// import ./probes.nix {
  inherit
    lib
    pkgs
    babel
    homes
    oses
    ;
}
# The rice's own checks, run against this flake's LibreWolf.
// self.inputs.firefox-rice.lib.mkChecks { inherit pkgs; }
