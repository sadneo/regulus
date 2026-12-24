# Gokapi (sh.): file sharing. Currently disabled.
{
  config,
  lib,
  pkgs,
  ...
}:

lib.mkIf config.regulus.server.enable {
  services.gokapi = {
    enable = false;
    package = pkgs.gokapi;
    environment = {
      GOKAPI_PORT = 53842;
    };
  };
}
