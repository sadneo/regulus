# Fragile behavior

Things that have broken, or break easily, and how to recognize them. When one
of these gets an automated check (see Phase 3 in [regulus.md](../regulus.md)),
note the check next to it.

## Nix and this repository

- **Moving definitions reorders lists.** The module system merges list
  definitions in import order, roughly reversed. Moving a definition to
  another file changes the order of `environment.systemPackages` or
  `home.packages`, which changes the hash but not the behavior. Diagnose with
  `nix run nixpkgs#nix-diff -- <old.drv> <new.drv>`. If only `system-path`
  or `home-manager-path` differs, compare the sorted outPaths. To compare
  against an older commit, use a scratch `git worktree add --detach`.
- **`nix eval` writes "Git tree is dirty" warnings to stderr.** Send stderr
  to `/dev/null` before hashing or diffing the output.
- **`builtins.getEnv` returns `""` in pure flake evaluation.** This is what
  broke the VNC launcher entry. Use the `host` argument instead. Look for
  other uses before trusting any of them.
- **Flakes see only git-tracked files.** Run `git add` on new files before
  evaluating.
- **The host has no `python3` on PATH.** Use `nix shell` or plain shell tools.
- **Defining an option inside `mkIf false` still errors if the option isn't
  declared.** A feature that sets options from an external module must import
  that module itself (hermes-agent did, before it was removed).
- **Stray `result` symlinks are GC roots.** `nix build` without `--no-link`
  leaves `/etc/nixos/result`, which keeps its closure from being collected.

## Desktop session

- **A sway `exec` and a systemd unit starting the same program.** This made
  `mako.service` crash-loop. mako, kanshi and sunshine were moved to units on
  2026-12-03, and fcitx5, bt-agent and nm-applet on 2026-12-18 (dotfiles `c5e0ce8`).
  Symptoms: two copies of a daemon, or a unit in `systemctl --user --failed`.
- **Session variables go in `environment.sessionVariables`.** PAM gives them
  to every session. `home.sessionVariables` reaches nothing here (Home Manager
  manages no shell), and `~/.config/fish` reaches only fish.
- **`~/.config/sway/dark.conf` is unmaintained** on purpose; see item 2 of
  session hygiene in [regulus.md](../regulus.md).
- **Units on `graphical-session.target` also start under GNOME.** Sway-only
  units must use `sway-session.target`.
- **wlvncc hangs after Waka suspends.** It can't recover from a dead socket,
  so Waka kills it before every suspend. Details in
  [vnc-remote.md](../features/vnc-remote.md).
- **wlvncc's GPU renderer shows a black window on Waka.** swayfx can't import
  its dmabufs (`EGL_BAD_MATCH`, "createImageFromDmaBufs failed" in the user
  journal), so the desktop entry passes `-s` (software rendering). Found
  2026-12-18 with wlvncc 0-unstable-2026-04-29 and swayfx 0.6.1. Tripwires:
  `wlvncc`, `swayfx`.

## Shells and SSH

- **fish as the login shell breaks tools that pipe a script over SSH stdin**
  (VS Code Remote-SSH, JetBrains Gateway, Zed, Cursor) and `ssh babel '…'`
  with bash-only syntax. See [vscode-remote.md](vscode-remote.md).

## Networking

- **`stable-ssid` MAC randomization breaks SBU eduroam** registration and
  connection. Keep it out of the networking profiles. See
  [network-security.md](../features/network-security.md).
- **Switching profiles at boot.** On Waka the normal entry is sensible and
  paranoid has its own entry. The running profile is in `/etc/networking-profile`. See
  [network-profiles.md](../features/network-profiles.md).
- **Tailscale through Proton depends on Protun constants** (table/fwmark
  245447468, rule priorities 32764/32765). Tripwire: `proton-vpn-api-core`.
  See [proton-vpn.md](../features/proton-vpn.md).

## Upstream packages

- **Workarounds outlive their reason, or stop working.** Each one is listed in
  `checks/tripwire-list.nix` with the version it was tested against; the
  `tripwires` check fails when that version moves, and `nixos-rebuild` warns
  on any machine that has the workaround.
- **LibreWolf could drop userChrome support.** Guarded by
  `librewolf-userchrome`. Renamed ids, classes and variables are caught by
  `librewolf-selectors`. Both checks come from the firefox-rice input.
- **LibreWolf profile directories have random names.** The rice installs into
  `programs.firefox-rice.profile`; if a profile is recreated, the CSS goes to
  the old directory without an error. `firefox-rice status` compares the link.
- **llama.cpp renames flags** (`--no-mmap` became `--load-mode`). Guarded by
  `llama-cpp-flags`.
- **i3status-rust, zellij and fonts reject or ignore config silently.** A bad
  block or keybind shows as an error in the bar or a refusal to start; a
  missing font falls back without a word. Guarded by `i3status-rust`,
  `zellij-config` and `fonts`.
- **The Obsidian and Godot wrappers replace upstream `.desktop` files.**
  Guarded by `desktop-wrappers`.

## Build cost

- **Unfree packages and overridden packages compile locally.** The official
  cache doesn't serve them. See [heavy-packages.md](heavy-packages.md).
