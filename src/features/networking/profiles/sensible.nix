{ config, lib, ... }:

lib.mkIf (config.regulus.networking.profile == "sensible") {
  services.resolved.settings.Resolve = {
    DNS = [ ];
    FallbackDNS = [ ];
    Domains = [ ];
    DNSOverTLS = false;
    DNSSEC = false;
    LLMNR = false;
    MulticastDNS = false;
  };
}
