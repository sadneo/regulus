# T3 Code on Babel and Waka

## Goal

Use the T3 Code desktop app on either host with Babel as the only backend for
projects, threads, and agents. Reuse Babel's existing Claude Code, OpenCode, and
Codex installs and logins. Do not copy credentials or move session data between
hosts.

## Approaches

- **Selected: direct Tailscale pairing.** Run one background user service on
  Babel and listen on its Tailscale IPv4 address only. Both apps connect to the
  same service without a T3 Connect account, public port, or separate tunnel.
- **SSH tunnel.** A loopback listener avoids direct tailnet access but needs a
  tunnel from Waka. Not selected.

## Configuration and activation

- Install T3 Code from the existing pinned unstable nixpkgs input on both
  hosts. Keep the pin and existing agent packages unchanged, including the
  stable Codex package; do not use T3 Code's bundled unstable Codex.
- Run `t3 serve` as a Home Manager user service on Babel only, binding
  `100.123.48.6:3773`. Retry if the tailnet address is not ready at startup.
  No firewall or lingering changes: Babel must be awake with an active user
  manager.
- Pair both desktop apps once and turn off their local environments. Keep
  pairing, provider settings, and credentials out of Nix. Use the existing
  Claude and OpenCode defaults and configure Codex to use its existing CLI.
- Apply with `nh home switch` on Babel; evaluate Waka's configuration and
  activate it if reachable. Check the Babel listener and provider availability.

## Session continuity

Use the Welcome page to import and continue eligible recent Claude Code and
Codex conversations from Babel. Existing OpenCode CLI sessions are not a
documented import source; keep those in OpenCode and start new T3 Code threads
for OpenCode work.

## First-run setup

1. On each host, apply its Home Manager configuration with `nh home switch`.
2. On Babel, stop the service with `systemctl --user stop t3code`, open the
   desktop app, and switch off **Settings → Environments → Local environment**.
   This avoids opening the same database in both the app and the service.
   Then run `systemctl --user start t3code`. On Waka, turn off **Local
   environment** as well.
3. On Babel, run `t3 pair` once per desktop. In the desktop app, open
   **Settings → Environments → Add environment** and paste that desktop's
   pairing URL. Keep the URL private and keep Babel awake and logged in.
4. Under **Settings → Providers**, select Babel, enable Claude Code and
   OpenCode, and use **Codex → Configure manually** for the installed CLI.
