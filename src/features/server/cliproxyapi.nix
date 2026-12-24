# CLIProxyAPI: exposes the Claude Code / Codex subscription logins as
# OpenAI/Anthropic-compatible APIs on 127.0.0.1:8317, for SillyTavern.
# Updates with the AI tools (nixpkgs-unstable).
#
# Log in once per provider (tokens land in /var/lib/cliproxyapi):
#   sudo -u cliproxyapi cliproxyapi -config /var/lib/cliproxyapi/config.yaml --claude-login -no-browser
#   sudo -u cliproxyapi cliproxyapi -config /var/lib/cliproxyapi/config.yaml --codex-login -no-browser
# In SillyTavern use Chat Completion > Custom (OpenAI-compatible), URL
# http://127.0.0.1:8317/v1, and the key from
#   sudo cat /run/agenix/cliproxyapi-api-key
{
  config,
  lib,
  pkgs-unstable,
  ...
}:

let
  cfg = config.services.cliproxyapi;
in
lib.mkIf config.regulus.server.enable {
  age.secrets.cliproxyapi-api-key.file = ../../../secrets/cliproxyapi-api-key.age;

  services.cliproxyapi = {
    enable = true;
    package = pkgs-unstable.cliproxyapi;
    settings = {
      # Local only: tailscale0 is trusted, so binding everywhere would expose it.
      server.host = "127.0.0.1";
      access.api-keys = [ { _secret = config.age.secrets.cliproxyapi-api-key.path; } ];
    };
  };

  # For the -login commands above.
  environment.systemPackages = [ cfg.package ];
}
