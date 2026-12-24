# Paperless NGX (pl.lstatic.fyi): document storage, tailnet only.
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
  services.paperless = {
    enable = true;
    port = 28981;
    settings = {
      PAPERLESS_AUTO_LOGIN_USERNAME = "paperless";
      PAPERLESS_URL = "https://pl.lstatic.fyi";
    };
  };

  services.nginx.virtualHosts."pl.lstatic.fyi" = vhosts.proxy config.services.paperless.port;
}
