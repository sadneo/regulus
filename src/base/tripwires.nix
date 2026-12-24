# Warn on nixos-rebuild when an upstream version moved under a workaround.
# The list and how to clear an entry: checks/tripwire-list.nix.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  tripwires = import ../../checks/tripwire-list.nix {
    inherit lib pkgs;
    os = config;
  };
in
{
  warnings = lib.mapAttrsToList (
    name: t:
    "tripwire ${name}: tested ${t.tested}, now ${t.current}. Re-test ${t.retest}. Then update `tested` in checks/tripwire-list.nix."
  ) (lib.filterAttrs (_: t: t.current != t.tested) tripwires);
}
