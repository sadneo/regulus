# The only public ingress. Add hostnames here to expose a service to the internet.
{ config, lib, ... }:

lib.mkIf config.regulus.server.enable {
  age.secrets.cloudflared-tunnel.file = ../../../secrets/cloudflared-tunnel.age;

  services.cloudflared = {
    enable = true;
    tunnels = {
      "0b57a122-89e6-417b-9ec9-db0ab6e57c59" = {
        credentialsFile = config.age.secrets.cloudflared-tunnel.path;

        ingress = {
          "id.lstatic.fyi" = "http://localhost:${toString config.services.pocket-id.settings.PORT}";
        };

        default = "http_status:404";
      };
    };
  };
}
