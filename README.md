# Regulus
*The most satisfied configuration in the world!*

My NixOS and Home Manager configurations for my machines:

- **babel**: desktop workstation and home server.
- **waka**: traveling companion, sharing its burdens with babel.

## Updating
`flake.lock` is shared by both machines. Update and commit on one machine, then
pull on the other before switching.

### Everything
On waka, delegate the burden with `--build-host babel`.

```sh
nix flake update
nh os switch
nh home switch
```

### Only the AI tools
AI tools, vscode and yt-dlp follow `nixpkgs-unstable`. Everything else remains on stable.

```sh
nix flake update nixpkgs-unstable
nh home switch
```

## To do
- how to verify config invariants and run regression checks.
- how to access dashboard
- how to recover regulus on a fresh machine (imperative stuff on my declarative system)
