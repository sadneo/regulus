{
  config,
  lib,
  pkgs,
  ...
}:

let
  tailscaleInterface = "tailscale0";
  captiveStateDir = "/run/network-security";
  captiveStateFile = "${captiveStateDir}/captive-dns-interface";

  hardenDnsLink = pkgs.writeShellApplication {
    name = "harden-dns-link";
    runtimeInputs = [
      pkgs.networkmanager
      pkgs.systemd
    ];
    text = ''
      interface="''${1:-}"
      if [[ -z "$interface" ]]; then
        exit 0
      fi

      type="$(nmcli -g GENERAL.TYPE device show "$interface" 2>/dev/null || true)"
      case "$type" in
        ethernet|wifi) ;;
        *) exit 0 ;;
      esac

      if [[ -r ${captiveStateFile} ]] && [[ "$(<${captiveStateFile})" == "$interface" ]]; then
        exit 0
      fi

      # Remove DHCP-provided DNS from physical links. Normal queries then use
      # resolved's global Quad9 route, while Tailscale keeps its split DNS link.
      resolvectl dns "$interface" ""
      resolvectl domain "$interface" ""
      resolvectl default-route "$interface" no
      resolvectl dnsovertls "$interface" yes
    '';
  };

in
lib.mkIf (config.regulus.networking.profile == "paranoid") {
  # systemd-resolved is reloaded, not restarted, on a switch, so the per-link
  # DNS settings hardenDnsLink made survive into the next profile. Without
  # this, a profile with no global DNS (sensible) cannot resolve anything.
  # Revert the physical links, then have NetworkManager push DHCP DNS again.
  regulus.specialisation.hooks.leave = ''
    for path in /sys/class/net/*; do
      interface="''${path##*/}"
      type="$(${pkgs.networkmanager}/bin/nmcli -g GENERAL.TYPE device show "$interface" 2>/dev/null || true)"
      case "$type" in
        ethernet|wifi) ${pkgs.systemd}/bin/resolvectl revert "$interface" ;;
      esac
    done
    ${pkgs.networkmanager}/bin/nmcli general reload dns-full
  '';

  networking = {
    nftables = {
      enable = true;
      tables.network-security = {
        family = "inet";
        content = ''
          set captive_dns_interfaces {
            type ifname
          }

          chain output {
            type filter hook output priority filter + 5; policy accept;

            oifname { "lo", "${tailscaleInterface}" } udp dport 53 accept
            oifname { "lo", "${tailscaleInterface}" } tcp dport 53 accept
            oifname @captive_dns_interfaces udp dport 53 accept
            oifname @captive_dns_interfaces tcp dport 53 accept
            udp dport 53 reject comment "Block plaintext DNS outside approved links"
            tcp dport 53 reject with tcp reset comment "Block plaintext DNS outside approved links"

            ip daddr 224.0.0.0/4 udp dport { 1900, 3702, 5353, 5355, 21027 } reject comment "Block IPv4 discovery multicast"
            ip6 daddr ff00::/8 udp dport { 1900, 3702, 5353, 5355, 21027 } reject comment "Block IPv6 discovery multicast"
            ip daddr 224.0.0.0/4 tcp dport 5355 reject with tcp reset comment "Block IPv4 LLMNR"
            ip6 daddr ff00::/8 tcp dport 5355 reject with tcp reset comment "Block IPv6 LLMNR"
            ip daddr 255.255.255.255 udp dport 21027 reject comment "Block Syncthing IPv4 discovery"
          }
        '';
      };
    };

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
      LLMNR = false;
      MulticastDNS = false;
    };
  };

  networking.networkmanager.dispatcherScripts = [
    {
      source = pkgs.writeShellScript "harden-physical-link-dns" ''
        case "$2" in
          up|dhcp4-change|dhcp6-change)
            ${lib.getExe hardenDnsLink} "$1"
            ;;
        esac
      '';
      type = "basic";
    }
  ];

  systemd.services = {
    harden-physical-link-dns = {
      description = "Remove plaintext DNS from active physical links";
      wantedBy = [ "multi-user.target" ];
      after = [
        "NetworkManager.service"
        "systemd-resolved.service"
      ];
      wants = [
        "NetworkManager.service"
        "systemd-resolved.service"
      ];
      serviceConfig.Type = "oneshot";
      script = ''
        for path in /sys/class/net/*; do
          ${lib.getExe hardenDnsLink} "''${path##*/}"
        done
      '';
    };

    tailscale-dns-exception = {
      description = "Disable DNS-over-TLS only for Tailscale split DNS";
      wantedBy = [ "multi-user.target" ];
      after = [
        "tailscaled.service"
        "systemd-resolved.service"
      ];
      wants = [
        "tailscaled.service"
        "systemd-resolved.service"
      ];
      partOf = [
        "tailscaled.service"
        "systemd-resolved.service"
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        for attempt in $(seq 1 60); do
          if ${pkgs.iproute2}/bin/ip link show ${tailscaleInterface} >/dev/null 2>&1; then
            ${pkgs.systemd}/bin/resolvectl dnsovertls ${tailscaleInterface} no
            exit 0
          fi
          sleep 1
        done
        echo "${tailscaleInterface} did not appear; MagicDNS exception was not applied." >&2
        exit 1
      '';
    };
  };

}
