# Workarounds that depend on an upstream version. Each one records the
# version it was last tested against; when the pinned package moves, it trips
# and names what to re-test. After re-testing, update `tested` (or delete the
# workaround and its entry).
#
# Read by the `tripwires` flake check (checks/tripwires.nix, which fails) and
# by src/base/tripwires.nix (which warns on every nixos-rebuild of a machine that
# has the workaround). `os` is that machine's NixOS config.
{
  lib,
  pkgs,
  os,
}:

let
  # Obsidian's wrapper names its Electron store path; that's the only place
  # the version is visible.
  obsidianElectron =
    let
      m = builtins.match ".*/nix/store/[a-z0-9]+-electron-([0-9.]+)/.*" pkgs.obsidian.installPhase;
    in
    if m == null then "unknown (wrapper changed shape)" else lib.versions.major (builtins.head m);
in
{
  librewolf = {
    current = lib.versions.major pkgs.librewolf-unwrapped.version;
    tested = "161";
    retest = "the rice, in ~/Projects/firefox-rice: `nix build .#vm-test`, then compare scripts/reference.sh output with reference/ (selectors are covered by the librewolf-selectors check)";
  };
  obsidian-electron = {
    current = obsidianElectron;
    tested = "45";
    retest = "the frame/initiatorOrigin patch in src/home/packages.nix: open Obsidian, check the journal for \"Cannot read properties of undefined (reading 'origin')\" and that \"Indexing vault\" finishes; drop the patch if upstream fixed it";
  };
  godot = {
    current = lib.versions.majorMinor pkgs.godot_4-mono.version;
    tested = "4.7";
    retest = "WLR_NO_HARDWARE_CURSORS in the Godot wrapper (src/home/packages.nix): try the editor without it";
  };
  swayfx = {
    current = pkgs.swayfx.version;
    tested = "0.6.1";
    retest = "the sway session: sway --validate, blur/dim/corners, and that it's not lagging far behind sway (${pkgs.sway.version}); also try dropping animation_duration_ms 0 from ~/.config/sway/config (0.6.1 aborted in close_anim_complete_callback while closing windows); and the wlvncc entry below";
  };
  wlvncc = {
    current = pkgs.wlvncc.version;
    tested = "0-unstable-2026-04-29";
    retest = "on Waka, `wlvncc babel` without -s: if the window shows Babel's desktop and `journalctl --user` has no \"createImageFromDmaBufs failed\", drop -s from src/home/desktop.nix. Also whether it still hangs after a suspend (the pkill in src/features/desktop/sway.nix)";
  };
  proton-vpn-api-core = {
    current = pkgs.python3Packages.proton-vpn-api-core.version;
    tested = "6.1.1";
    retest = "src/features/protonvpn.nix: that FWMARK in src/lib.rs is still 245447468 and protun's rules still sit at 32764/32765, then on Waka with Proton connected `ip rule` and `tailscale status` (babel's endpoint for waka should be the Proton exit IP)";
  };
}
// lib.optionalAttrs os.programs.gamescope.enable {
  gamescope = {
    current = os.programs.gamescope.package.version;
    tested = "3.17.0";
    retest = "capSysNice = false in src/features/gaming.nix (\"has a bug with steam\"; the bug wasn't recorded): turn it on and launch a game through Steam with gamescope";
  };
}
// lib.optionalAttrs os.services.sillytavern.enable {
  sillytavern = {
    current = os.services.sillytavern.package.version;
    tested = "1.19.1";
    retest = "the configFile override in src/features/server/sillytavern.nix: see whether the module's default config works now";
  };
}
// lib.optionalAttrs os.services.llama-cpp.enable {
  llama-cpp = {
    current = os.services.llama-cpp.package.version;
    tested = "1.0.0";
    retest = "load-mode = \"none\" in src/features/llama-cpp.nix (llama.cpp issue #19482, ROCm mmap hang): try loading a model without it";
  };
}
