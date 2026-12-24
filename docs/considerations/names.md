# Names that things depend on

Renaming any of these breaks something, often silently. Check this list
before renaming a machine, a monitor setup, the tailnet or an option.

## Machine names

The key in `src/machines/registry.nix` is the machine's identity everywhere:

- `flake.nix` builds `nixosConfigurations.<name>` and
  `homeConfigurations."aidan@<name>"` from the registry keys, and passes the
  key to Home Manager as `host`.
- `src/machines/<name>/os.nix` sets `networking.hostName`, which must equal the
  key. Features look themselves up with
  `machines.${config.networking.hostName}` (`src/features/server/web.nix`,
  `paperless.nix`, `sillytavern.nix`), and peers are "every machine except
  this hostname" (`src/base/users.nix`, `src/features/networking/syncthing.nix`,
  `src/features/server/git-backup.nix`).
- `checks/networking.nix` lists `"babel"` and `"waka"` explicitly.
- `secrets/secrets.nix` reads `registry.waka.sshKey`.
- Outside the repo: `~/.ssh/config` host entries (`babel`, `babel-code`) and
  Syncthing device names.

## Branches on a specific machine

These compare `host` to a name, so a third machine silently gets the wrong
behavior. Laptop behavior now reads `role` from `src/machines/registry.nix`.

- `src/home/desktop.nix`: `targetHost = if host == "babel" then "waka" else "babel"`.

## Tailnet name

`tail936b48.ts.net` is hard-coded in `src/home/features/t3code.nix` (the VS Code
URL handler) and in Waka's `~/.ssh/config` (see
[vscode-remote.md](vscode-remote.md)). Renaming the tailnet breaks both.

## Display outputs

Connector names change with cables, docks, ports and sometimes kernel
updates.

- `src/machines/registry.nix`: each machine's `monitors` (kanshi profiles, built in
  `src/home/features/sway.nix`) and `vncOutput` (`eDP-1` on Waka, `HEADLESS-1` on
  Babel). Babel's profiles also name `HEADLESS-1`, since a kanshi profile
  must match every connected output.
- `src/machines/waka/home.nix`: dock profiles use `DP-1` and `HDMI-A-2`.
- `~/.config/sway/babel.conf`: `DP-1` for workspace 1, and `HEADLESS-1`,
  which exists only because the file runs `swaymsg create_output` once. A second headless output would be
  `HEADLESS-2`.

## Disks and hardware

- `src/machines/*/hardware.nix`: filesystems by UUID. Reformatting changes them.
- `src/machines/waka/os.nix`: `resume_offset=4128768` is the swapfile's physical
  offset. Recreating or moving `/var/lib/swapfile` changes it and breaks
  hibernation.
- Wake-on-LAN (`src/machines/registry.nix`) depends on Babel's interface name
  `enp6s0` and its MAC.

## Terms

- Options live under `regulus.*`. The networking profile option was renamed
  from `local.networking.profile`.
- Networking uses "profile" everywhere: `regulus.networking.profile`,
  `/etc/networking-profile`, and the specialisation names `paranoid` and
  `sensible`. Renaming a profile changes its boot entry and
  `checks/networking.nix`.
- Moonshine replaced Sunshine. Older notes and process names may still say
  `sunshine`.
- Systemd targets: sway-only units use `sway-session.target`;
  `graphical-session.target` also covers GNOME.
