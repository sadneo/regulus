# T3 Code Home Manager Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans or superpowers:subagent-driven-development. Steps use checkboxes.

**Goal:** Install the same T3 Code desktop on both hosts, backed only by Babel.

**Architecture:** A shared Home Manager module installs T3 Code. Only Babel gets a user service, with a direct Tailscale listener and the existing agent CLIs.

**Tech Stack:** Nix, Home Manager, systemd, Tailscale, `nh`.

**Spec:** `docs/superpowers/specs/2026-11-26-t3code-home-manager-design.md`

## Global Constraints

- Use the pinned unstable input; do not change the lock or replace agent CLIs.
- Listen on `100.123.48.6:3773` only; no cloud relay, firewall, or lingering changes.
- Leave provider settings, pairing, and credentials out of Nix.

## Review Focus

- A Waka activation must not spawn any T3 service.
- No wildcard listener, even if Tailscale is not up when the service starts.
- Use the pinned stable Codex CLI instead of a wrapper-selected unstable CLI.
- Existing Home Manager and networking checks must still evaluate.
- Do not claim Waka is activated unless the remote switch actually ran.

## Task 1: Install and Activate

**Files:** `modules/home/home.nix`, `modules/home/t3code.nix`, `tests/t3code.nix`.

**Interfaces:** Consume the shared module arguments `host`, `pkgs-unstable`,
`lib`, and `config`. Produce a `t3code` package on each host and
`systemd.user.services.t3code` only on Babel.

- [x] Write Nix assertions that exercise both evaluated configurations:
  package provenance, Babel-only unit, exact bind address, and restart policy.
- [x] Run `nix eval --impure --json --file tests/t3code.nix`; expect missing T3.
- [x] Import the module from `home.nix`. Disable the unstable package's
  automatic Codex injection so the service can use the Home Manager profile.
  Define a Babel-only `t3 serve --host 100.123.48.6 --port 3773` unit with
  `Restart=on-failure`, a retry delay, and no startup rate limit.
- [x] Repeat the Nix assertions; expect success. Evaluate both activation
  derivations and run `nix eval --impure --json --file modules/networking/checks.nix`.
- [x] Run `nh home switch /etc/nixos -c aidan@babel`; check unit state, listening
  address, HTTP response, and compiled CLI version. Try Waka activation only
  if reachable (offline during this run). Report in-app pairing and provider steps.
- [x] Review scoped changes and commit approved configuration and docs locally.

Review follow-up: Documented first-run desktop ordering to avoid a database
lock and added a systemd assertion to prevent startup pairing secrets from
reaching the journal. Both builds and the Babel listener were rechecked.
