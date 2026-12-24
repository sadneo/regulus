# Pocket ID (id.lstatic.fyi): OIDC provider, public through cloudflared.
{ config, lib, ... }:

lib.mkIf config.regulus.server.enable {
  age.secrets.pocket-id-env.file = ../../../secrets/pocket-id-env.age;

  services.pocket-id = {
    enable = true;
    settings = {
      APP_URL = "https://id.lstatic.fyi";
      PORT = 1411;
      TRUST_PROXY = true;
    };

    environmentFile = config.age.secrets.pocket-id-env.path;
  };
}
