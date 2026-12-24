# Fails when any workaround in checks/tripwire-list.nix trips. Babel enables
# every feature the list depends on, so its config covers all entries.
{
  lib,
  pkgs,
  babel,
}:

let
  tripwires = import ./tripwire-list.nix {
    inherit lib pkgs;
    os = babel;
  };

  tripped = lib.filterAttrs (_: t: t.current != t.tested) tripwires;
  report = lib.concatStrings (
    lib.mapAttrsToList (name: t: ''
      ${name}: tested ${t.tested}, now ${t.current}
        re-test ${t.retest}
    '') tripped
  );
in
pkgs.runCommand "tripwires" { } (
  if tripped == { } then
    "touch $out"
  else
    ''
      cat >&2 <<'EOF'
      Upstream versions moved under these workarounds:

      ${report}
      After re-testing, update `tested` in checks/tripwire-list.nix.
      EOF
      exit 1
    ''
)
