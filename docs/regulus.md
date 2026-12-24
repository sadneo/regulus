# Regulus handoff

Status as of 2026-12-22. Read this first if you are picking up the Regulus work.
For the repository layout and conventions, see [architecture.md](architecture.md).

## What Regulus is

Regulus consolidates this NixOS config and the main dotfiles into one
repository, and uses the Firefox rice as a flake input. The goal is maximum
control over the computing environment without perpetual maintenance:

> Regulus should make the ideal computing environment reproducible,
> verifiable, extensible, and resistant to the passage of time, without
> making it painful to change deliberately.

Principles: declarative, reproducible, composable, discoverable, consistent,
observable, regression-resistant, recoverable, and fast to iterate. The last
one matters as much as the others. The rule is to be **declarative where
practical and mutable where beneficial**. Slow rebuilds are the main concern
with the whole project.

Two ideas drive most of the decisions:

- **Machines are small.** A machine file describes what is unique about the
  machine and composes existing features; it does not implement them.
- **Fragile behavior becomes a check.** When something breaks silently
  (LibreWolf updates breaking CSS, Sidebery tab desync, config drift,
  networking assumptions), encode the expectation as an automated check
  instead of rediscovering it.

## Roadmap

| # | Step | Status |
|---|---|---|
| 1 | Freeze Firefox rice development | **Done**, and lifted on 2026-12-22 when the rice became a flake. |
| 2 | Restructure the existing NixOS repository | **Done**, merged into `main` |
| 3 | Identify fragile behaviors and create system checks | **Done**. Flake checks are in place. |
| 3½ | Session hygiene: dotfiles merge, GTK, tray, machine facts | **Done**. Activation and verification are a [rollout follow-up](#rollout-follow-up). |
| 4 | Bring in the main dotfiles | **Done**. Imported under `src/dotfiles/` and wired into Home Manager. |
| 5 | Rethink the consolidated architecture (modes, build cost) | Waka uses one networking specialisation in source. See Phase 5 below. |
| 6 | Use the Firefox rice as a flake input | Active on Waka. Babel is deferred during the freeze. |
| 7 | Rename the project to Regulus and update T3 Code | |
| 8 | Privatize and archive the two original repositories (NixOS config, dotfiles) | |
| 9 | Publish Regulus | |

Sidebery-specific improvements are on the backlog. Consolidation comes
before new features.

## Phase 2: what was done

Branch `regulus/phase-2`, on top of `main` (`fd637f2`). The structural commits:

| Commit | Change | Output hashes |
|---|---|---|
| `c8bbe8c` | `scripts/output-hashes.sh` | n/a |
| `676107b` | Move files into `machines/ base/ features/ home/ checks/` | Identical |
| `5f773a0` | Split `base` and `server` into `regulus.*` features; machine registry; `mkOs`/`mkHome`; home features | See below |
| `6837c27` | `nix fmt` (nixfmt-tree) and `checks.lint` (nixfmt, statix, deadnix) | Identical |
| `7c25f7a` | Docs: `architecture.md`, `AGENTS.md`, path updates | n/a |
| `471ae63` | Fixes: Babel's VNC launcher entry; `wake-desktop` hint path | Babel OS and home change (intended) |

After these, the branch also carries the changes made on `main` in the
meantime, rewritten for the new layout: T3 Code ssh-remote links (`853557b`),
hermes-agent removal (`5c6f486`) and the NixOS 26.11 update (`3d6f46f`).

Hash results for `5f773a0`: Waka's OS is identical, and Babel's `paranoid`
and `sensible` specialisations are identical. Babel's former `debug` specialisation
and both home generations differ **only in package list order**. The sorted
outPaths are identical, and `nix-diff` showed no other differences.

What exists now:

- `src/machines/registry.nix`: Tailscale IP, Syncthing ID and SSH key for each
  machine. It is passed as the `machines` argument to all NixOS and Home
  Manager modules. Peers are derived as "every machine except this one".
  `secrets/secrets.nix` reads Waka's key from it.
- `src/features/*`, each gated by `regulus.<name>.enable`: `desktop` (sway,
  gnome, fonts, input-method, audio, bluetooth), `gaming`, `onepassword`,
  `containers`, `virtualbox`, `llama-cpp`, `server` (one file per service,
  with shared helpers in `server/vhosts.nix`).
- `src/features/networking/` is always on. The profile is
  `regulus.networking.profile` (renamed from `local.networking.profile`), and
  every profile is still built as a specialisation. Profiles are `paranoid`
  and `sensible`. The `debug` profile was removed on 2026-12-03; its tools are
  now installed in both (`src/features/networking/diagnostics.nix`).
- `src/home/features/*`: `sway`, `shell/{foot,zellij,tmux,direnv}`, `t3code`
  (`regulus.t3code.server.enable`), `dev-networking`
  (`regulus.dev-networking.enable`).
- Home Manager is still **standalone**. This was deliberate: it keeps
  user-level changes quick and avoids sudo.

## Verification toolkit

```sh
nix flake check                                        # lint, tripwires, probes
nix fmt                                                # fix formatting
nix eval --impure --json --file checks/networking.nix  # every profile × machine
nix eval --impure --file checks/t3code.nix
scripts/output-hashes.sh > /tmp/before   # then refactor, then:
scripts/output-hashes.sh | diff /tmp/before -
```

## Lessons from Phase 2

Moved to [considerations/fragile-behavior.md](considerations/fragile-behavior.md)
("Nix and this repository"), with the other fragile behaviors.

## Phase 3: checks

### What a check is for

A check earns its place if it **can fail on a day nobody touched
`/etc/nixos`**. It tests what the configuration relies on but doesn't control:
upstream packages, hardware, external services, and behavior end to end.

Assertions that restate a configuration value (`port == 3829`) are left out.
They only fail when someone edits that line, and whoever edits it reads it.
The exception is a line whose reason isn't visible where it is written, such
as T3 Code's `StandardOutput = "null"` (it prints a pairing secret). Prefer a
comment; add a check only if getting it wrong would be dangerous.

Flake checks run offline on updates (`nix flake check`). A check is rebuilt
only when what it inspects changes. Add targeted checks as fragile behaviors
recur.

### Flake checks (done 2026-12-04)

In `checks/default.nix`, wired into `checks.x86_64-linux`. Run one with
`nix build --no-link .#checks.x86_64-linux.<name>`.

| Check | Fails when |
|---|---|
| `tripwires` | An upstream version moved under a workaround listed in `checks/tripwire-list.nix`: LibreWolf (the rice), Obsidian's Electron (the frame/`initiatorOrigin` patch), Godot (`WLR_NO_HARDWARE_CURSORS`), SillyTavern (the `configFile` override), llama.cpp (`load-mode`, issue #19482), swayfx (`animation_duration_ms`), wlvncc (`-s`, the suspend `pkill`), gamescope (`capSysNice = false`), Proton (Protun constants). The failure says what to re-test; then update `tested`. `nixos-rebuild` also prints tripped entries as warnings (`src/base/tripwires.nix`). |
| `librewolf-userchrome` | LibreWolf's `libxul.so` no longer contains the `toolkit.legacyUserProfileCustomizations.stylesheets` pref or the `userChrome.css` name, so userChrome support was removed. From firefox-rice. |
| `librewolf-selectors` | An id, class or variable used in the rice no longer exists in LibreWolf as that kind of name. From firefox-rice. |
| `llama-cpp-flags` | A key in `services.llama-cpp.settings` is no longer a `llama-server` flag (as when `--no-mmap` became `--load-mode`). |
| `fonts` | A font family named by foot, fuzzel or the i3status-rust icons is not provided by any font installed on that machine. |
| `i3status-rust` | i3status-rust rejects the bar config: an unknown block, icon set or option. |
| `desktop-wrappers` | Obsidian or Godot doesn't have exactly one launcher entry, or the entry doesn't run the wrapper with its flags, or its icon doesn't resolve. |
| `zellij-config` | `zellij setup --check` rejects the keybinds or the default layout. |
| `lint` | nixfmt, statix, deadnix. |

Each probe was checked by breaking what it guards in a scratch copy.
`checks/networking.nix` and `checks/t3code.nix` predate the rule; they are
mostly the config-restating kind and stay as impure scripts for now.

### Not covered yet

- **`yt-transcript`** lives unmanaged in `~/.local/bin` and gets yt-dlp from
  `nix-shell -p`, the channel rather than the flake's pinned unstable. Move it
  into `src/home/` as a `writeShellApplication` on `pkgs-unstable.yt-dlp`.
- **How the rice renders** is a VM test in the firefox-rice repo (`vm-test`),
  kept out of these checks because it is slow and needs KVM.
- **Wrapped `.desktop` files drop their field codes.** The `sed` in
  `src/home/packages.nix` replaces the whole `Exec=` line, so Obsidian loses `%u`
  (`obsidian://` links open Obsidian without the link) and Godot loses its
  file argument (opening a `project.godot` doesn't open the project). Fix the
  `sed` to replace only the command, then have `desktop-wrappers` check that
  the field codes survive.

## Phase 3½: session hygiene

These touch the sway and fish files that Phase 4 imports, so cleaning them
first is cheaper. Audited on both machines on 2026-12-18; owner decisions
are recorded under each item.

Order: (1) merge the dotfiles forks, (2) GTK, cursor and session
environment, (3) tray and lock screen, (4) machine facts and Wake-on-LAN.
Items 2–4 were written on 2026-12-18. Activation and verification are tracked below.

### 1. Dotfiles forks merged (done 2026-12-18)

Both machines were on `~/.dotfiles` commit `99a4c4d` with different
uncommitted edits, each holding half the fixes. They were merged into
`c5e0ce8..3e8fd12` (sway, fish, git, opencode, yt-transcript), pushed, and
Waka was reset onto them; the old working trees are in
`~/.local/state/dotfiles-merge-backup/` on each machine. Result:

- Sway no longer execs fcitx5, bt-agent or nm-applet (they are units; Babel
  ran fcitx5 and bt-agent twice). Takes effect at the next sway login.
- One `swayidle` in `~/.config/sway/config` for both machines; the
  remote-mode check keeps Babel awake. Babel's copy in `babel.conf` is gone.
- `waka.conf` is tracked and uses `$wallpaper`, so it follows light/dark.
- opencode's Grafana MCP server was nested under a `servers` key, which
  opencode reads as a server named "servers"; it is now `mcp.grafana`.

### 2. GTK, cursor and session environment (written 2026-12-18)

Found: the sway light/dark files set `gtk-theme` to `Yaru-Blue-light` /
`Yaru-Blue-dark`, which don't exist (the installed names were `Yaru-blue`
and `Yaru-blue-dark`), and Home Manager wrote `Orchis` without installing
it. GTK apps fell back to Adwaita. The cursor was Bibata-Modern-Ice 20 in
sway's seat, Bibata-Modern-Classic 24 in gsettings, and unset elsewhere.
`env.fish` variables reached only fish shells, and `home.sessionVariables`
reached nothing (Home Manager manages no shell). Sessions also had a literal
`$PATH` entry in `PATH`, from `PATH = "$HOME/.local/bin:$PATH"` in
`src/base/environment.nix`.

Done:

- **Orchis** (owner's choice, over Yaru-blue), Papirus-Light and
  Bibata-Modern-Ice 20 come from `gtk` and `home.pointerCursor` in
  `src/home/desktop.nix`, which also write them to dconf with
  `color-scheme = prefer-light`. fuzzel reads the same icon theme. sway's
  `seat xcursor_theme` in `light.conf` already matched. `yaru-theme` is no
  longer installed.
- The `gsettings` block in `light.conf` is removed.
- Session variables live in `environment.sessionVariables`
  (`src/base/environment.nix`), which PAM gives every session: sway, units' child
  processes, SSH and fish. `home.sessionVariables` in `src/home/packages.nix` is
  gone. `PATH` is now a list, so no literal `$PATH`.
- `env.fish` dropped `GTK2_RC_FILES`, `ICON_THEME` and the wrong
  `GNUPGHOME`; the rest is duplicated in Nix until the first login on the
  rebuilt system, then the file is deleted.

**Dark theme: not maintained** (owner's call). `dark.conf` is kept only as a
reference for switching back to dark colors; it hasn't been included since
`d663f12` (2026-02-25). Don't edit it or keep it in step. It still has its
own `gsettings` block with the broken Yaru names; whoever revives it should
replace that with `gtk.colorScheme = "dark"` and a dark Orchis variant.

### 3. Tray and lock screen (written 2026-12-18)

Found: the bar has `tray_output none`, but `network-manager-applet` and
udiskie's tray icon ran as units. NixOS configured gtklock (with
`monitor-priority = "DP-5"`, a monitor neither machine has), but sway, its
keybinds and swayidle all use swaylock.

Done: **no tray** (owner's call): the nm-applet unit is removed and udiskie
runs with `tray = "never"` (it still automounts). **swaylock stays; gtklock
is removed** from `src/features/desktop/sway.nix`. swaylock's PAM service comes
from `programs.sway`.

### 4. Machine facts and Wake-on-LAN (written 2026-12-18)

`src/machines/registry.nix` now has `role`, `monitors`, `vncOutput` and
`wakeOnLan` (documented at the top of the file).

| Was | Now |
|---|---|
| `isLaptop = host == "waka"` in `src/home/features/sway.nix` | `role == "laptop"`; the battery-check timer is laptop-only too |
| kanshi profiles for Waka in `src/home/features/sway.nix` | One profile per machine from `monitors`, plus a primary-only one (Babel's DP-2 is unplugged as of 2026-12-18); Waka's dock profiles in `src/machines/waka/home.nix` |
| `output` blocks in `~/.config/sway/babel.conf` | Babel's kanshi profiles; the file keeps only workspace 1 and the HEADLESS-1 setup |
| VNC output picked by hostname | `vncOutput` |
| `wake-desktop` with `desktopMac = null`, installed on Babel itself (`src/features/server/`) | `src/features/networking/wake-on-lan.nix`: Babel arms WoL on `enp6s0`; Waka gets `wake-babel` |

A kanshi profile must match every connected output, so Babel's name
`HEADLESS-1` (`wlr-randr` shows it). Applying a profile enables every output
in it, and kanshi restarts on every Home Manager switch, so Babel's profiles
run `remote-reapply`, which turns the physical monitors off again when
remote mode is on (expect a one-second flash).

`wake-babel` is a LAN broadcast: it works only from the same network (Waka
at home), not over Tailscale, and the BIOS must allow wake (not checked).

### Rollout follow-up

Verify rollout on Waka and complete any outstanding steps there. Defer Babel's
rollout until the owner explicitly lifts the production freeze.

1. Before the first Home Manager activation on each machine, reconcile local
   edits and back up the existing files. See
   [live-linked dotfiles](architecture.md#live-linked-dotfiles).
2. Apply the NixOS and Home Manager configurations, then log out and back in
   to sway. Verify the session environment, themes, display profiles, and
   session services.
3. After confirming the session variables are present, retire the old
   `env.fish` on that machine.
4. Once the freeze is lifted, check that Babel's BIOS allows Wake-on-LAN and
   verify `wake-babel` from Waka on the same LAN.

### Kept as is

- **GNOME stays as a fallback session** (owner's call). GDM and
  `services.desktopManager.gnome` remain enabled, so a few GNOME user
  services (gvfs-goa, gnome-initial-setup's copy worker) also start under
  sway. Sway-only units must use `sway-session.target`.

## Decisions taken

- Option namespace: `regulus.*`.
- Features are always imported and enabled per machine, so that modes can
  turn them off.
- Networking keeps the term "profile" (docs, `/etc/networking-profile`,
  specialisation names).
- Home Manager stays standalone.
- statix's `repeated_keys` rule is disabled (`statix.toml`), because
  grouping settings by topic is the house style.
- Generated `hardware.nix` files are formatted and linted like everything
  else.
- **The checkout stays at `/etc/nixos`.** It is owned by `aidan:users`, so
  `mkOutOfStoreSymlink` can link into it directly. `scripts/fix-permissions.sh`
  restores the expected ownership and modes (`--check` only reports).
- **Syncthing syncs only `~/Documents` and `~/Media`,** not `~/.config`.
- **Source repos:** dotfiles are the bare repo at `~/.dotfiles`. The Firefox
  rice stays a separate, public repo (checkout at `~/Projects/firefox-rice`).
- **Modes: only the `paranoid` and `sensible` network profiles.** `debug` is
  removed; its diagnostic tools and Wireshark are installed in both. A
  headless server mode (no graphical output) may come later.
- **Wake-on-LAN comes from the machine facts file** (`src/machines/registry.nix`).

## Phase 5: modes and build cost

Waka's normal system generation uses `sensible` and includes only the
`paranoid` specialisation. `nhh spec` can activate either the installed
parent or a named specialisation. See [Networking profiles](features/network-profiles.md)
for verification and recovery. Babel retains both specialisations during the
production freeze.

Waka dry runs at the same lockfile, before building either snapshot:

| NixOS build plan | Step 4 baseline | Step 5 |
| --- | ---: | ---: |
| System variants | 3 | 2 |
| Derivations to build locally | 59 | 46 |
| Paths to substitute | 17 | 19 |
| Cache download | 6.0 MiB | 7.1 MiB |

The first evaluations took about 51 and 38 seconds on Waka, respectively.
Those are single observations on a running laptop. The dry runs measure
planned work at Waka's existing cache state. Home Manager evaluated to the
same generation on both snapshots.

Replaying the previous `nixpkgs-unstable` pin from before `242c293` produced
a different Waka Home Manager generation. At the same cache state its dry
run planned three local derivations, while the current generation was
already available. This measures the cache state for those pins, not the
cost of fetching a future update.

The Waka-only networking check, lint and system build passed. The owner
verified that both boot entries select the expected profiles. On the
running `sensible` generation, ordinary DNS used the DHCP-provided resolver,
tailnet DNS and inbound SSH worked, and nftables was active. Runtime
networking under `paranoid` and the live round trip still need a console test.

Keep packages next to their features and keep Home Manager standalone.
Investigate costly packages individually when measurements justify a change.
Revisit a separate headless configuration when there is a concrete need for
one.

## Phase 6: the Firefox rice

The rice stays its own repository, because it has its own test harness, design
docs and reference images, and breaks on LibreWolf's schedule rather than
NixOS's. It provides a Home Manager module, the `firefox-rice` command and
checks. Regulus provides the personal preferences, each machine's profile name
and the proxy policy. See [LibreWolf and the rice](features/librewolf.md).

- **LibreWolf is not pinned separately.** That would hold back browser security
  updates; `flake.lock` and the `librewolf` tripwire already make upgrades
  deliberate.
- **Waka:** Home Manager links the active profile's `chrome/` to the rice,
  the original directory is backed up, and `firefox-rice status` reports
  `up to date`.
- **Remaining:** the [first switch](features/librewolf.md#first-switch-on-a-machine)
  on Babel once the freeze is lifted.

## Recommendations not yet decided

- **Publishing (Phases 7–9).** Give Regulus a fresh public history and keep
  the two old repos as private, read-only archives (the "yearbook").
  Before publishing, audit the Syncthing IDs, Tailscale IPs, MAC addresses,
  SSH key comments, disk UUIDs and resume offset, and server hostnames, and
  add a `checks.public-safety` grep. The `.age` files are fine to publish.

. **Where system packages live.** Today: `src/base/environment.nix` (general
   CLI and toolchains), `src/features/networking/diagnostics.nix` (network
   tools), `src/features/llama-cpp.nix`, `src/home/packages.nix` (user apps). Options
   are discussed in the Phase 5 notes.

## Known loose ends

- `docs/features/network-security.md` still mentions `modules/configuration.nix` in
  its historical design notes. That file no longer exists; the notes were
  left as they were.
- `~/.config` is in group `syncthing` for no current reason.
- `/etc/nixos` on `main` still has group-writable files from the old
  `chmod-etc-nixos.sh`. Run `scripts/fix-permissions.sh` after merging.
