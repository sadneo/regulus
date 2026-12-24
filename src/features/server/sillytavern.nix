# SillyTavern (st.lstatic.fyi), tailnet only.
{
  config,
  lib,
  machines,
  ...
}:

let
  inherit (machines.${config.networking.hostName}) tailscaleIp;
  vhosts = import ./vhosts.nix { inherit tailscaleIp; };
  port = config.services.sillytavern.port;
in
lib.mkIf config.regulus.server.enable {
  services.sillytavern = {
    enable = true;
    port = 3829;
    whitelist = false;
    # OVERRIDE FOR NOW. Package is not legit right now
    configFile = "${config.services.sillytavern.package}/lib/node_modules/sillytavern/default/config.yaml";
  };

  services.nginx.virtualHosts = {
    "st.lstatic.fyi" = vhosts.proxy port;
    # Plain HTTP on the same port at the Tailscale address, for clients that
    # use the bare IP. SillyTavern only accepts its configured Host.
    "sillytavern-tailscale" = {
      listen = [
        {
          addr = tailscaleIp;
          inherit port;
        }
      ];
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString port}";
        proxyWebsockets = true;
        extraConfig = ''
          proxy_set_header Host st.lstatic.fyi;
        '';
      };
    };
  };
}
