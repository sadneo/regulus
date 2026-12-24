# Proton VPN app, with its Protun NetworkManager plugin (needed for Stealth),
# and Tailscale's own traffic routed through Proton while Proton is connected.
# See docs/features/proton-vpn.md.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  apiCore = pkgs.python3Packages.proton-vpn-api-core;

  # Protun's routing (proton-vpn-api-core src/protun/nm_protun_service/netlink.rs):
  # a default route via proton0 in table FWMARK, used by unmarked packets at
  # priority 32765. Tailscale marks its own sockets 0x80000/0xff0000 and sends
  # them to `main` at priority 5210, so they would leave on the physical link
  # and bypass Proton. This rule, ahead of Tailscale's, sends them to Protun's
  # table instead. With Proton disconnected the table is empty and the lookup
  # falls through to Tailscale's rules.
  protunTable = "245447468"; # proton-vpn-api-core src/lib.rs FWMARK
  tailscaleBypassMark = "0x80000/0xff0000";
  rulePriority = "5200";

  ruleArgs = "priority ${rulePriority} fwmark ${tailscaleBypassMark} lookup ${protunTable}";
in
{
  options.regulus.protonvpn.enable = lib.mkEnableOption "the Proton VPN app, with Tailscale carried through it";

  config = lib.mkIf config.regulus.protonvpn.enable {
    environment.systemPackages = [ pkgs.proton-vpn ];

    # Registers nm-protun-service and its D-Bus policies. Without it the app
    # hides the Protun protocols, Stealth included.
    networking.networkmanager.plugins = [ apiCore ];

    assertions = [
      {
        # Protun's replies arrive on the physical link while the route back
        # to their source points at proton0; a strict filter drops them.
        assertion =
          config.networking.firewall.checkReversePath != true
          && config.networking.firewall.checkReversePath != "strict";
        message = "regulus.protonvpn needs networking.firewall.checkReversePath = \"loose\" (or false).";
      }
    ];

    systemd.services.tailscale-via-proton = {
      description = "Route Tailscale's own traffic through Proton VPN when connected";
      wantedBy = [ "multi-user.target" ];
      before = [ "tailscaled.service" ];
      path = [ pkgs.iproute2 ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        for family in -4 -6; do
          ip "$family" rule del ${ruleArgs} 2>/dev/null || true
          ip "$family" rule add ${ruleArgs}
        done
      '';
      preStop = ''
        for family in -4 -6; do
          ip "$family" rule del ${ruleArgs} 2>/dev/null || true
        done
      '';
    };
  };
}
