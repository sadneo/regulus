# Heavy packages

Candidates for removing or limiting to babel. Measured on babel on
2026-12-03.

Babel is the AMD desktop and server. Waka is the Intel laptop. Both currently
get everything in `src/home/packages.nix` and `src/base/environment.nix`.

## Compiled locally

The official binary cache doesn't serve unfree packages, or packages whose
derivation we change, so these are compiled on our machines after each update.
They cost the most rebuild time.

| Package | Where | Why it builds locally | Options |
| --- | --- | --- | --- |
| VirtualBox | `src/features/virtualbox.nix` (babel) | `enableExtensionPack = true` makes it unfree, so the whole of VirtualBox compiles. Rebuilt 3 times since mid-October. | No VMs are left in it, so disable `regulus.virtualbox`. Alternatively drop `enableExtensionPack` to get the prebuilt package, losing USB 2/3 passthrough, VRDP and disk encryption. |
| aseprite | `src/home/packages.nix` | Unfree, so a C++ build on every version bump. | Babel only, or remove. |
| stirling-pdf | `src/home/packages.nix` | Partly unfree, so a Java/Gradle build. | Babel only, or remove. The NixOS service could run it on babel and serve it to waka over Tailscale. |
| t3code | `src/home/features/t3code.nix` | The `enableCodex = false` override takes it out of the cache. | Keep. The override is deliberate. |

Vagrant was also built locally. It was removed on 2026-12-03.

## Large downloads, repackaged rather than compiled

These build quickly but take a lot of download and disk space. Sizes are
closure sizes, which include dependencies that are often shared (Electron, Qt,
JDKs), so removing one saves less than its listed size.

| Package | Closure | Notes |
| --- | --- | --- |
| `android-studio` | 4.6 GiB | Pulls in JDKs 17, 21 and 25. |
| `pkgs-unstable.chatgpt` | 4.1 GiB | |
| `libreoffice-qt6-fresh` | 3.4 GiB | Probably still wanted on the laptop. |
| `prismlauncher` | 3.2 GiB | Mostly JDKs. |
| `losslesscut-bin` | 2.0 GiB | |
| `gimp` | 1.9 GiB | |
| `godot_4-mono` | 1.8 GiB | Includes .NET. |
| `zeal`, `linphone` | ~1.5 GiB each | |

The shared Home Manager profile now uses Tectonic for TeX. Full TeX Live,
Google Cloud SDK, and Tesseract were removed from that profile.

## Useless on waka

- `amdgpu_top` and `btop-rocm` only matter on AMD GPUs. Waka has Intel
  graphics. Use plain `btop` there.
- `moonlight-qt` (1.3 GiB) goes the other way. It's the streaming client and
  babel is the Moonshine host, so it belongs on waka more than on babel.

## Shared system packages (`src/base/environment.nix`)

- Neovim's wrapper supplies GCC for on-demand Tree-sitter parser builds. The
  shared .NET SDK and Node.js were removed. Use a project dev shell for those
  toolchains.
- `services.languagetool` (387 MiB) and OBS in `src/features/desktop`.
- `regulus.gaming` is on for waka. Turning it off drops Steam and gamescope if
  the laptop isn't used for gaming.

## How to limit something to babel

Move it from `src/home/packages.nix` to `home.packages` in
`src/machines/babel/home.nix`. For a larger set, add a toggle such as
`src/home/features/heavy.nix`. Run `scripts/output-hashes.sh` before and after
to confirm babel's output stays the same.

## Re-measuring

Find which installed paths were built locally (no `cache.nixos.org`
signature):

```sh
nix path-info -r --json /run/current-system ~/.local/state/home-manager/gcroots/current-home \
  | jq -r 'to_entries[] | select((.value.signatures // []) | map(test("cache.nixos.org")) | any | not)
           | "\(.value.narSize) \(.key)"' \
  | sort -rn | head -40
```

Recent local build logs are in `/nix/var/log/nix/drvs`.
