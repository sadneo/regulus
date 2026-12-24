# Network Security Plan

> Networking now lives in `src/features/networking/`, with `paranoid` and `sensible`
> profiles. See [network-profiles.md](network-profiles.md) for
> current behaviour. The design notes below include unimplemented proposals.

This document captures the remaining network-security direction for this NixOS
configuration.

## Goals

### Might mess things up
- Use encrypted DNS with strict DNS-over-TLS.
- Provide a deliberate captive-portal escape hatch.
- Use OpenSnitch for application-level outbound visibility and control.

### SBU eduroam and `stable-ssid`

Using `stable-ssid` MAC address randomization caused trouble while setting up
SBU eduroam. The generated network identity interfered with getting the device
registered and connected reliably, so that setting should not be part of this
plan.

## Current Problems

- Mixing Cloudflare and Quad9 DNS resolvers would produce inconsistent filtering
  behavior depending on which resolver answers a given query.

## Outbound Model

A strict outbound port allowlist is not the right default here. Browsers,
Tailscale, package managers, Steam, Discord, and Cloudflare Tunnel use dynamic
destinations and common ports such as HTTPS. A malicious application can also
hide inside the same common protocols.

Use OpenSnitch for per-application outbound decisions rather than a strict
outbound port allowlist.

## OpenSnitch

OpenSnitch remains the application-level outbound firewall.

Expected allow rules include:

- Tailscale
- `systemd-resolved` to Quad9 DNS-over-TLS
- NetworkManager and DHCP behavior
- NTP/time synchronization
- Nix and system update traffic
- Browsers and other user-approved applications

OpenSnitch is also useful for identifying applications that bypass the system
resolver by directly using DNS, DoH, or their own network stacks.

## DNS-over-TLS Overview

Normal DNS usually uses plaintext UDP or TCP port `53`. On public Wi-Fi, that
means the network can observe, redirect, block, or forge DNS answers.

DNS-over-TLS wraps DNS queries in a TLS connection, usually TCP port `853`.
Applications still ask the local system resolver. On NixOS, that local resolver
is `systemd-resolved` listening on `127.0.0.53`. `systemd-resolved` then opens
the encrypted upstream connection.

Conceptually:

```text
Application
  -> systemd-resolved on 127.0.0.53
  -> TLS on TCP 853
  -> Quad9 resolver
```

DoT protects against the local network reading or modifying DNS traffic between
the host and the configured resolver.

DoT does not hide:

- The fact that the host is talking to Quad9.
- Destination IPs contacted after DNS resolution.
- Timing and traffic volume.
- Queries from applications that bypass the system resolver.
- Browser-managed DoH if enabled separately.
- DNS rebinding attacks by itself.

## DNS Rebinding

DoT does not prevent DNS rebinding. It authenticates and encrypts transport to
the resolver, but it does not decide whether a public hostname should be allowed
to resolve to a private IP address.

Actual DNS rebinding protection requires a filtering local resolver or proxy
that blocks private-address answers for public domains, with exceptions for
Tailscale and homelab/private domains.

Decision for now:

- Deploy strict DoT first.
- Defer DNS rebinding filtering as a separate hardening project.

## DNS Provider Decision

Use Quad9 filtered DNS instead of Cloudflare.

Quad9 provides:

- Encrypted DNS support.
- DNSSEC validation on the resolver side.
- Malware, phishing, and command-and-control domain blocking.
- A security-focused nonprofit operating model.

Quad9 DoT endpoints:

```text
9.9.9.9#dns.quad9.net
149.112.112.112#dns.quad9.net
```

Tradeoffs:

- Better passive protection against known malicious domains.
- Possible false positives.
- No personal allowlist on the public filtered resolver.
- Not a replacement for browser security, OS updates, or application-level
  controls.

Do not mix Quad9 with Cloudflare in the same resolver list. Cloudflare neutral
answers and Quad9 filtered answers would produce inconsistent security behavior.

## DoT Mode

Use strict DoT, not opportunistic DoT.

Strict mode means:

- DNS must use TLS.
- If TLS fails, DNS fails.
- The system does not silently fall back to plaintext DNS.

This is the right model for untrusted networks because opportunistic DoT can be
downgraded by blocking TCP `853`.

## DNSSEC

Quad9 validates DNSSEC upstream. Local DNSSEC validation in `systemd-resolved`
can be revisited later, but the first implementation should keep local DNSSEC
validation disabled for reliability.

Initial policy:

- Strict DoT to Quad9.
- Provider-side DNSSEC validation.
- Local `systemd-resolved` DNSSEC disabled.

## NixOS DNS Implementation

The core system DNS policy should be implemented with NetworkManager and
`systemd-resolved`:

```nix
networking.networkmanager = {
  enable = true;
  dns = "systemd-resolved";
};

services.resolved = {
  enable = true;

  settings.Resolve = {
    DNS = [
      "9.9.9.9#dns.quad9.net"
      "149.112.112.112#dns.quad9.net"
    ];
    FallbackDNS = [ ];
    Domains = [ "~." ];
    DNSOverTLS = true;
    DNSSEC = false;
  };
};
```

Important details:

- `dns = "systemd-resolved"` makes NetworkManager hand DNS to resolved.
- `DNS` uses IP addresses plus TLS certificate names.
- `FallbackDNS = [ ]` prevents hidden fallback resolvers.
- `Domains = [ "~." ]` makes Quad9 the default route for ordinary DNS names.
- `DNSOverTLS = true` makes encryption mandatory.

## Tailscale DNS Exception

Tailscale MagicDNS normally uses `100.100.100.100` on port `53`. That is not
public DoT, but it is reached through Tailscale's protected network path.

Strict global DoT can break MagicDNS if `systemd-resolved` tries to use TLS for
Tailscale's resolver. The intended solution is:

- Keep strict DoT for normal physical-interface DNS.
- Allow Tailscale MagicDNS on `tailscale0`.
- Disable DoT only for the Tailscale DNS link if needed.
- Preserve split DNS for tailnet domains.

This may need a small systemd integration that reapplies the per-link DNS
setting when Tailscale creates or reconfigures `tailscale0`.

## Captive Portals

Captive portals often block strict DoT before login. The chosen behavior is a
manual, temporary escape hatch rather than opportunistic downgrade.

Normal mode:

- Strict DoT to Quad9.
- No plaintext fallback.
- Plain DNS blocked except for required Tailscale/captive cases.

Temporary captive mode should be exposed through commands similar to:

```text
captive-dns on
captive-dns off
```

`captive-dns on` should:

- Find the active physical default-route interface.
- Read the DHCP-provided DNS server for that network.
- Temporarily allow plaintext DNS for that link.
- Temporarily route DNS through the captive network resolver.
- Let the user visit an HTTP portal trigger such as `http://neverssl.com`.

`captive-dns off` should:

- Remove the plaintext DNS override.
- Restore strict Quad9 DoT.
- Restore outbound DNS restrictions.
- Leave the Tailscale DNS exception intact.

The override should be runtime-only so rebooting returns to strict mode.

## File Placement

`network-security.nix` should own shared network-security policy:

- Quad9 DoT settings
- Tailscale DNS exception
- Captive-portal helper
- OpenSnitch baseline

`modules/configuration.nix` should keep service enablement, but duplicate
resolver policy should be removed from it.

`flake.nix` should import `network-security.nix` for both hosts.

## Implementation Order

1. Remove duplicate resolver policy from `modules/configuration.nix`.
2. Import `network-security.nix` into both Waka and Babel configurations.
3. Configure strict Quad9 DoT.
4. Add the Tailscale DNS exception.
5. Add the captive DNS toggle.
6. Add or tune OpenSnitch baseline rules.
7. Build both host configurations.
8. Switch one host at a time and test recovery paths.

## Verification Checklist

- Both NixOS configurations evaluate and build.
- Normal DNS uses Quad9 over TCP `853`.
- Plain DNS on physical interfaces is not used in normal mode.
- Tailscale MagicDNS still resolves tailnet names.
- Captive mode enables portal login and can be cleanly disabled afterward.
