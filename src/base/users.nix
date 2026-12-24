{
  config,
  lib,
  pkgs,
  machines,
  ...
}:

let
  otherMachines = lib.filterAttrs (name: _: name != config.networking.hostName) machines;
in
{
  users.defaultUserShell = pkgs.fish;
  users.users.aidan = {
    isNormalUser = true;
    description = "Aidan";
    shell = pkgs.fish;
    extraGroups = [
      "networkmanager"
      "wheel"
      "docker"
    ];
    openssh.authorizedKeys.keys = lib.mapAttrsToList (_: m: m.sshKey) otherMachines ++ [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDu1JPmOPYXbGYL+/SiJdGhPjVbj2pW64JObiFfSvoHU" # AL shortcuts
    ];
  };
}
