# Self-hosting: websites and services under lstatic.fyi, plus git and backup
# endpoints. Public traffic arrives through the Cloudflare tunnel; everything
# else is served only on this machine's Tailscale address.
{ lib, ... }:

{
  imports = [
    ./web.nix
    ./cloudflared.nix
    ./pocket-id.nix
    ./sillytavern.nix
    ./cliproxyapi.nix
    ./paperless.nix
    ./gokapi.nix
    ./git-backup.nix
  ];

  options.regulus.server.enable = lib.mkEnableOption "self-hosted services";
}
