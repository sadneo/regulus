# Docs

- [architecture.md](architecture.md): repository layout and conventions.
- [regulus.md](regulus.md): project handoff, roadmap and open decisions.

## Features

How a feature works, how to use it, and its open issues.

- [network-profiles.md](features/network-profiles.md): the `paranoid` and
  `sensible` networking profiles.
- [network-security.md](features/network-security.md): network security design
  notes, including unimplemented proposals.
- [dev-networking.md](features/dev-networking.md): Waka → Babel development
  networking.
- [librewolf.md](features/librewolf.md): LibreWolf, the firefox-rice input and
  personal preferences.
- [proton-vpn.md](features/proton-vpn.md): Proton VPN on Waka, with Tailscale
  carried through it.
- [vnc-remote.md](features/vnc-remote.md): VNC remote access between the
  machines.

## Considerations

Read before changing things that break easily.

- [fragile-behavior.md](considerations/fragile-behavior.md): things that have
  broken, or break easily, and how to recognize them.
- [names.md](considerations/names.md): names that other things depend on.
- [heavy-packages.md](considerations/heavy-packages.md): packages that are
  large or compiled locally.
- [vscode-remote.md](considerations/vscode-remote.md): fish as the login shell
  breaks VS Code Remote-SSH and similar tools.

`superpowers/` holds generated design specs and plans.
