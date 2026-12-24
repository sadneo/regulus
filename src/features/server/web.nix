{
  config,
  lib,
  machines,
  ...
}:

let
  vhosts = import ./vhosts.nix { inherit (machines.${config.networking.hostName}) tailscaleIp; };
in
lib.mkIf config.regulus.server.enable {
  age.secrets.cloudflare-acme-token.file = ../../../secrets/cloudflare-acme-token.age;

  security.acme = {
    acceptTerms = true;
    defaults.email = "aidanwle@gmail.com";
    certs."lstatic.fyi" = {
      dnsProvider = "cloudflare";
      # Wait for Cloudflare DNS instead of querying authoritative servers over blocked plaintext DNS.
      extraLegoFlags = [
        "--dns.propagation-wait"
        "60s"
      ];
      extraDomainNames = [
        "st.lstatic.fyi"
        "pl.lstatic.fyi"
        "dol.lstatic.fyi"
      ];
      group = "nginx";
      credentialFiles."CF_DNS_API_TOKEN_FILE" = config.age.secrets.cloudflare-acme-token.path;
    };
  };

  services.nginx = {
    enable = true;
    recommendedGzipSettings = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;

    virtualHosts = {
      "lstatic.fyi" = vhosts.static "/srv/www/root";
      "dol.lstatic.fyi" = vhosts.static "/srv/www/dol";
    };
  };
}
