let
  # aidan's SSH key (for re-encrypting secrets locally)
  user = (import ../src/machines/registry.nix).waka.sshKey;

  # host key (for decryption at boot)
  host = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDPGgY0/D3x8Y17c4DIDjZXKJXelkdhETbA8ZIxdpZzL";

  all = [
    user
    host
  ];
in
{
  "cloudflare-acme-token.age".publicKeys = all;
  "cloudflared-tunnel.age".publicKeys = all;
  "pocket-id-env.age".publicKeys = all;
  "cliproxyapi-api-key.age".publicKeys = all;
}
