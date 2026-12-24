# Proton VPN

`regulus.protonvpn.enable` (`src/features/protonvpn.nix`, on Waka) installs the
Proton VPN app (`protonvpn-app`) and registers its Protun NetworkManager
plugin. While Proton is connected, Tailscale's own traffic (WireGuard, DERP
and control-plane connections) goes through Proton, so Babel stays reachable
over Tailscale from a network that only lets Proton out.

## Modes

| Mode | Proton | Tailscale | Babel reached via |
| --- | --- | --- | --- |
| Direct | off | on | the physical link |
| Proton | on (Stealth or any Protun protocol) | on | Proton, then the tailnet |

Babel is not an exit node. Internet traffic leaves through Proton when it is
connected, and through the local network otherwise.

## How it works

- **Stealth needs the plugin.** Stealth is Protun over TLS (`ProtunTLS`). The
  app offers it only when NetworkManager has the `protun` plugin, which
  `networking.networkmanager.plugins` installs along with its D-Bus policies.
- **Protun routing.** Protun puts `default dev proton0` in table `245447468`
  (its fwmark) and sends unmarked packets there with a rule at priority 32765.
- **Tailscale would bypass it.** tailscaled marks its sockets
  `0x80000/0xff0000` and sends them to `main` at priority 5210, which is
  checked before Protun's rule. `tailscale-via-proton.service` adds
  `priority 5200 fwmark 0x80000/0xff0000 lookup 245447468` for IPv4 and IPv6.
  With Proton disconnected, the table is empty and the lookup falls through.
- **Reverse-path filter.** Must be loose (the nixpkgs default); the feature
  asserts it.
- **DNS.** Babel and Waka run `sensible` (for the China trip, December
  2026), which has no global DNS. Protun gives `proton0` Proton's resolver
  (`10.2.0.1`) with DNS priority -1500, which makes it exclusive: the
  physical link's DHCP resolver should get `Default Route: no` while Proton
  is up. If it doesn't, queries can go to the local (possibly poisoned)
  resolver outside the tunnel. Under `paranoid`, port 53 to `10.2.0.1` is
  rejected and resolution uses Quad9 over TLS through the tunnel instead.

## Known failure modes

- **Proton crashes.** A clean disconnect removes Protun's routes. A crash
  leaves `unreachable default` in table 245447468, which now blocks Tailscale
  too. Reconnect Proton, or `sudo ip route flush table 245447468`.
- **IPv6.** If Proton's IPv6 support is off, the IPv6 table is empty and
  Tailscale's IPv6 paths leave on the physical link. Turn on IPv6 in the app,
  or check that `ip -6 route show table 245447468` has a default route.
- **Proton's kill switch.** Not tested with Tailscale. Leave it off unless
  you test it.
- **Upstream.** The table number and rule priorities are Protun constants. A
  tripwire in `checks/tripwire-list.nix` fires when `proton-vpn-api-core` moves.

## Testing

On Waka, with Proton connected over Stealth:

```fish
ip rule                                    # 5200 rule present, before 5210
ip route show table 245447468              # default dev proton0
ip route get 1.1.1.1 mark 0x80000          # dev proton0, not the Wi-Fi link
curl -4 https://icanhazip.com              # Proton exit IP
tailscale netcheck                         # IPv4 = Proton exit IP
resolvectl status                          # proton0: 10.2.0.1, Default Route: yes
                                           # Wi-Fi link: Default Route: no
resolvectl query example.com               # answered via proton0
```

On Babel:

```fish
tailscale status | grep waka               # direct endpoint, or relay "…"
tailscale ping waka
```

A direct endpoint at Proton's exit IP shows the tailnet is carried by Proton.
A relay is still carried by Proton if `tailscale netcheck` on Waka reports
the Proton IP. If either shows the cellular or hotspot IP, Tailscale is
bypassing Proton.
