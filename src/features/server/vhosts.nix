# nginx virtual host helpers: HTTPS with the lstatic.fyi wildcard-ish
# certificate, listening only on the Tailscale address.
{ tailscaleIp }:

let
  tailnetTls = {
    forceSSL = true;
    useACMEHost = "lstatic.fyi";
    listen = [
      {
        addr = tailscaleIp;
        port = 443;
        ssl = true;
      }
    ];
  };
in
{
  proxy =
    port:
    tailnetTls
    // {
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString port}";
        proxyWebsockets = true;
      };
    };

  static = root: tailnetTls // { inherit root; };
}
