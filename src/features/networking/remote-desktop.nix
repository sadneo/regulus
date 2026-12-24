# VNC between the machines, over Tailscale only. Game streaming is Moonshine
# (src/features/moonshine.nix).
# See docs/features/vnc-remote.md and src/home/features/sway.nix for the session side.
{
  programs.wayvnc.enable = true;
}
