# Networking profiles

Both OS configurations import `src/features/networking/` through `src/base/`; it is
always active. The profile is `regulus.networking.profile`. Shared desktop
settings are in `src/features/desktop/`; Babel's hosting is in `src/features/server/`.

Both machines use `sensible` in the normal boot entry. Waka builds only
`paranoid` as a specialisation. Babel still builds both named specialisations.

| Profile | DNS | Host firewall | Custom outbound filtering |
| --- | --- | --- | --- |
| paranoid | Quad9, mandatory DoT, no fallback | nftables | Plain DNS and discovery blocked, with explicit exceptions |
| sensible | Network-provided DNS through resolved | nftables | None |

Shared services retain their existing configuration: Tailscale, SSH, Moonshine
(babel), WayVNC, Syncthing and Taildrop. SSH password authentication remains disabled.
Syncthing retains explicit tailnet peers and disabled discovery/relays. Avahi,
LLMNR and mDNS remain disabled.

Both profiles install the network diagnostic tools (DNS, capture, routing,
Wi-Fi, throughput, HTTP/TLS and process tools) and Wireshark capture
permission for aidan (new group membership requires a new login). Under
paranoid, outbound filtering still applies: plain DNS tools such as `dig`
against an outside resolver are blocked. The former `debug` profile (firewall
off) was removed.

## Build and select

Build/install the host's configuration using your usual `nh os` workflow.
The parent build includes all specialisations. Newly created Nix files must be
tracked by Git before a Git-backed flake build sees them; an explicit path
flake (`path:/etc/nixos`) also includes untracked files.

On Waka, select the normal boot entry for sensible or the paranoid
specialisation for stricter networking. For a live switch after installing
the parent generation:

```sh
nhh spec            # show the active profile, default and specialisations
nhh spec paranoid
nhh spec sensible
```

`nhh` (`src/base/nhh.nix`) runs `switch-to-configuration switch` for the
selected generation, using the installed parent for its default profile.
It then runs the `regulus.specialisation.hooks.leave` hook of the
generation it left and the `enter` hook of the one it entered, echoing every
command. Hooks run only through `nhh`, not at boot or on rebuild.

Booting the chosen profile is the cleanest transition because paranoid's scripts modify runtime
DNS-link settings, and resolved is reloaded rather than restarted on a switch,
so those settings outlive the switch. Paranoid's `leave` hook therefore runs
`resolvectl revert` on physical links and `nmcli general reload dns-full` to
restore NetworkManager's DNS settings. After a live switch, verify
`resolvectl status` and `sudo nft list ruleset`; if a link still has no DNS
servers, reactivate the physical connection. Connection profiles and Tailscale preferences are
shared mutable state, not isolated per specialisation.

There is no captive-portal toggle implemented. Use sensible for portal login.
Paranoid retains the existing exception hooks but no command populates them.

## Verify

```sh
nix eval --impure --json --file checks/networking.nix --apply 'checks: checks.waka'
```

This evaluates Waka's default and paranoid system derivations and checks firewall,
DNS policy, dispatcher/unit presence, Tailscale, SSH and capture configuration.
On Waka, keep the previous generation available in the boot menu. From the
console, boot each profile, then test a live round trip from sensible to
paranoid and back. After each transition, check the active profile, ordinary
DNS, tailnet DNS, SSH and nftables. If a transition fails, boot the previous
working generation from the boot menu.
