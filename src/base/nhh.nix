# `nhh spec <name>`: switch to an installed profile live and run its hooks.
#
# Each configuration (the parent and every specialisation) stores its own
# hooks under /etc/regulus/hooks/. When switching, nhh runs the leave hook of
# the generation being left, then the enter hook of the one entered, both
# after the new generation is active. Hooks run only through nhh, not at boot
# or on nixos-rebuild.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.regulus.specialisation.hooks;

  hook =
    kind: text:
    pkgs.writeShellScript "regulus-${kind}-hook" ''
      set -euxo pipefail
      ${text}
    '';

  nhh = pkgs.writeShellApplication {
    name = "nhh";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gnused
    ];
    text = builtins.readFile ./nhh.sh;
  };
in
{
  options.regulus.specialisation.hooks = {
    leave = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = "Commands run (as root, traced) after `nhh spec` switches away from this configuration.";
    };
    enter = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = "Commands run (as root, traced) after `nhh spec` switches to this configuration.";
    };
  };

  config = {
    environment.systemPackages = [ nhh ];

    environment.etc = lib.mkMerge (
      lib.mapAttrsToList (
        kind: text:
        lib.mkIf (text != "") {
          "regulus/hooks/${kind}".source = hook kind text;
        }
      ) cfg
    );
  };
}
