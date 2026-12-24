# User configuration files

## Babel production freeze

**Babel is production. Keep it running and reachable.** While the user is away,
an out-of-memory event or loss of connectivity may be unrecoverable. This freeze
stays in effect until the user explicitly lifts it.

- Do not build or rebuild Babel's NixOS or Home Manager configuration, locally
  or remotely. Do not deploy, switch, test-activate, roll back, or reboot Babel.
- Do not run jobs on Babel or use it as a remote builder or test target. Do not
  change its running configuration, restart services, or touch networking,
  firewall, DNS, SSH, or Tailscale settings that Babel relies on.
- These rules apply to automation, delegated work, and repository-wide commands
  as well. Before running a check or deployment across machines, verify that it
  cannot build for Babel, send work to it, or change anything it relies on for
  connectivity. Skip the command if you cannot verify that.
- If you notice a problem with Babel, report it to the user. Do not attempt
  remediation while the freeze is in effect.

## Git commits

- Use Conventional Commits for every commit subject. Write `type: summary` or
  `type(scope): summary`, with a concise imperative summary. Use a type that
  describes the change, such as `feat`, `fix`, `docs`, `refactor`, or `chore`.
- Make small, self-contained commits. Keep each commit focused on one logical
  change and include the files needed to make that change complete.
- Order commits so prerequisites come before the changes that depend on them.
  Keep each intermediate commit coherent and reviewable on its own.

## NixOS layout

See `docs/architecture.md` for the full layout and conventions, and
`docs/considerations/` before changing anything listed there as fragile. In
short:

- `src/machines/<name>/os.nix` and `src/machines/<name>/home.nix` are the entry points
  for each machine's OS and Home Manager configuration. They hold only what is
  unique to the machine and enable features. Cross-machine facts (Tailscale
  IPs, Syncthing IDs, SSH keys) are in `src/machines/registry.nix`.
- `src/base/` is configuration every machine gets, with no toggles.
- `src/features/` holds optional NixOS capabilities, each behind a
  `regulus.<feature>.enable` option: `desktop/`, `gaming.nix`, `server/` (one
  file per service), and so on.
- `src/features/networking/` is always active. Its profiles are `paranoid` (also
  the default) and `sensible`, selected by `regulus.networking.profile`.
- `src/home/` is the shared Home Manager configuration; optional parts live in
  `src/home/features/`. Home Manager is built separately from NixOS.

Checks:

- `nix flake check`: lint, plus tripwires and probes for upstream changes
  (`checks/default.nix`; see "Phase 3: checks" in `docs/regulus.md` for what
  belongs there). One check: `nix build --no-link .#checks.x86_64-linux.<name>`.
- `nix build --no-link .#checks.x86_64-linux.lint`: formatting and lint
  (`nix fmt` fixes formatting).
- `nix eval --impure --json --file checks/networking.nix`: all networking
  profiles on every machine.
- `nix eval --impure --file checks/t3code.nix`: T3 Code invariants.
- `scripts/output-hashes.sh`: output paths of every configuration. Compare
  before and after a refactor to prove it changed nothing.

OpenCode has read/write permission for the listed program directories under
`~/.config`, but permission does not make files in `/nix/store` writable.
Check whether a file is a symlink before editing it.

## Home Manager–managed configuration

Edit the Nix source for these files rather than their symlinks under `~/.config`:

| Program | Managed files under `~/.config` | Nix source |
| --- | --- | --- |
| foot | `foot/foot.ini` | `src/home/features/shell/foot.nix` |
| fuzzel | `fuzzel/fuzzel.ini` | `src/home/features/sway.nix` |
| direnv | `direnv/direnv.toml`, `direnv/lib/hm-nix-direnv.sh` | `src/home/features/shell/direnv.nix` |
| i3status-rust | `i3status-rust/config-default.toml` | `src/home/features/sway.nix` |
| kanshi | `kanshi/config` | `src/home/features/sway.nix` (from `src/machines/registry.nix`); Waka's dock profiles in `src/machines/waka/home.nix` |
| tmux | `tmux/tmux.conf` | `src/home/features/shell/tmux.nix` |
| zellij | `zellij/config.kdl`, `zellij/layouts/default.kdl` | `src/home/features/shell/zellij.nix` |
| systemd | Existing user units under `systemd/user/` | Home Manager modules; custom units in `src/home/features/sway.nix` |

The foot and tmux directories also contain ordinary, manually editable theme
files. Management is per file, not necessarily per directory.

## Live-linked dotfiles

`src/home/dotfiles.nix` links individual files from `src/dotfiles/` into
`~/.config` and `~/.local/bin` on Home Manager activation. Edit the checkout
for those files and reload the application as needed. Before a machine's first
activation, reconcile any edits from its existing files and back them up. See
[Architecture](docs/architecture.md#live-linked-dotfiles).

Files outside the module's mappings, such as `fish/fish_variables`,
`fish/secrets.fish`, and untracked theme files, remain managed in the home
directory.
