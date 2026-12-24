# VNC remote access: needs and findings

Status: core fix implemented, not yet tested on Babel.

- `wayvnc-watch` is removed. A VNC disconnect changes nothing on either machine.
- Babel has a `remote-mode` user unit (`src/home/features/sway.nix`), toggled with
  `Mod4+Shift+u` (`~/.config/sway/scripts/toggle-remote-mode.sh`, bound in
  `~/.config/sway/babel.conf`). Starting it disables every non-headless output
  after 1 s and holds a logind sleep inhibitor; stopping it re-enables them.
  Babel's swayidle skips lock and suspend while it is active. It is cleared on
  logout and reboot.
- Waka kills `wlvncc` before every suspend or hibernate
  (`powerManagement.powerDownCommands` in `src/features/desktop/sway.nix`). wlvncc
  can't escape a dead socket: its read loop ignores the close request, its
  write blocks without dispatching events, and it treats `recv` errors as
  success (`src/sockets.c`). Reconnect after resume.
- No VNC password, by choice: the tailnet is single-user.
- Not done: Wake-on-LAN and a bar indicator.

## The original bug

Closing Waka's lid while viewing Babel freezes the VNC session; reconnecting
needs a new session and the old `wlvncc` window has to be `pkill`ed.

Cause, from the config:

1. Waka's lid closes, so Waka suspends (`HandleLidSwitch = suspend-then-hibernate`
   in `src/machines/waka/os.nix`) and the VNC connection drops without a clean close.
2. Babel's `wayvnc-watch` (`src/home/features/sway.nix`) sees zero clients and runs
   `disconnect()`: it locks Babel, re-enables the physical monitors (the OLED
   comes back on, a burn-in risk) and stops the idle inhibitor.
3. Babel's `swayidle` (`~/.config/sway/babel.conf`) then locks it at 8 min and
   suspends it at 10 min, so Babel can become unreachable.
4. After Waka resumes, `wlvncc` hangs on the dead socket and won't close. This is
   a separate, viewer-side bug.

The watcher treats "the last viewer left" as "the user is back at the desk."

## Needs

### Babel as server (used from Waka and the phone)

- WayVNC always runs on `HEADLESS-1` on the Tailscale address. The current
  `wayvnc.service` already restarts itself.
- **Remote mode** is an explicit toggle: the same keybind turns it on and off,
  whether pressed locally or over VNC. A viewer disconnecting never changes it.
- In remote mode:
  - All physical monitors go off about a second after the toggle.
  - No idle lock and no suspend.
  - The lock, sleep and hibernate keybinds are probably disabled too, so a
    mistap on the phone can't cut off access.
- The phone only needs to see and reach the windows; layout doesn't matter.
  "Monitors off" should therefore **disable** the outputs rather than just power
  them off. Disabling moves their workspaces onto `HEADLESS-1`, the only output
  VNC captures. With power-off alone, the windows stay on dark screens VNC can't
  show.
- SSH as well as the GUI. SSH is already set up.
- Uses:
  - From Waka: in another room of the dorm, or far enough away that going back
    to reset the desktop isn't an option.
  - From the phone: pausing a YouTube video from bed, or a quick check on the
    move.
- Later: Wake-on-LAN for when you forget to arm remote mode.
- Gaming: Moonshine/Moonlight on Babel (`src/features/moonshine.nix`), replacing
  Sunshine.

### Waka as server (used from the phone, rarely from Babel)

- WayVNC always runs on `eDP-1` on the Tailscale address.
- The lid stays open and the laptop stays awake. Waka has no `waka.conf`, so it
  never idles on its own; only closing the lid suspends it.
- You must be able to unlock `swaylock` over VNC from the phone. Not verified.
- Others seeing the laptop being used is fine.
- Waka needs no remote mode. Disconnects should do nothing; today the watcher
  locks Waka when the phone disconnects.
- From Babel it's rare: both machines are on and within reach, and VNC just saves
  using the KVM switch.
- The library case is dropped, so there's no timed hosting window to build.

### Waka as viewer

- Lid-close suspend stays as it is.
- After resume, the viewer must close cleanly so a fresh connection can be made.
  Automatic reconnect isn't required.

## Open issues

- **Neither WayVNC has a password.** There's no `~/.config/wayvnc/config`, so
  anyone on the tailnet can connect, and Babel in remote mode never locks.
  Whether this needs a password depends on who is on the tailnet. Unanswered.
- Turning remote mode off from somewhere else lights up the OLED and lets Babel
  idle-suspend while you're away. That was requested, but it's a footgun.
- `sway-idle-inhibit` is a logind `--what=idle` lock. It may not stop the
  `swaylock` and `systemctl suspend` that `swayidle` calls directly. Verify.
- When remote mode ends, are the disabled outputs re-enabled with their
  workspaces back in place? Workspace 1 is assigned to `DP-1`; other workspaces
  may stay on `HEADLESS-1`.

## Acceptance test

With someone at Babel who can see the panel: arm remote mode, use VNC from Waka,
close Waka's lid for more than 10 minutes, then reconnect. Check that:

- the OLED stayed dark;
- Babel stayed awake and unlocked;
- the windows are reachable on `HEADLESS-1`;
- the old viewer window on Waka could be closed.
