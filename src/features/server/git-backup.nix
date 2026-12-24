# SSH-only git remotes (/srv/git, git-shell) and a restic backup target
# (/srv/backups), both writable from my other machines.
{
  config,
  lib,
  pkgs,
  machines,
  ...
}:

let
  keys = lib.mapAttrsToList (_: m: m.sshKey) (
    lib.filterAttrs (name: _: name != config.networking.hostName) machines
  );
in
lib.mkIf config.regulus.server.enable {
  users.users = {
    git = {
      isSystemUser = true;
      group = "git";
      home = "/srv/git";
      createHome = true;
      homeMode = "0750";
      shell = "${pkgs.git}/bin/git-shell";
      openssh.authorizedKeys.keys = keys;
    };

    backup = {
      isSystemUser = true;
      group = "backup";
      home = "/srv/backups";
      createHome = true;
      homeMode = "0750";
      shell = pkgs.bashInteractive;
      openssh.authorizedKeys.keys = keys;
    };
  };

  users.groups = {
    git = { };
    backup = { };
  };

  services.openssh.settings.AllowUsers = [
    "aidan"
    "git"
    "backup"
  ];

  systemd.tmpfiles.rules = [
    "d /srv/git 0750 git git -"
    "d /srv/backups 0750 backup backup -"
  ];
}
