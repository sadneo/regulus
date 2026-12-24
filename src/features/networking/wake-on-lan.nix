# Wake-on-LAN from src/machines/registry.nix: a machine with `wakeOnLan` arms it
# on its wired interface, and every other machine gets `wake-<name>`.
{
  config,
  lib,
  pkgs,
  machines,
  ...
}:

let
  self = config.networking.hostName;
  wakeable = lib.filterAttrs (_: m: m ? wakeOnLan) machines;
  own = wakeable.${self} or null;
in
{
  networking.interfaces = lib.optionalAttrs (own != null) {
    ${own.wakeOnLan.interface}.wakeOnLan.enable = true;
  };

  environment.systemPackages = lib.mapAttrsToList (
    name: m:
    pkgs.writeShellScriptBin "wake-${name}" ''
      # A LAN broadcast: works only on the same network as ${name}.
      exec ${pkgs.wakeonlan}/bin/wakeonlan ${m.wakeOnLan.mac}
    ''
  ) (lib.removeAttrs wakeable [ self ]);
}
