# Syncthing between my machines only: explicit tailnet peers, with discovery,
# relays and NAT traversal disabled. Folders are managed in the GUI.
{
  config,
  lib,
  machines,
  ...
}:

let
  peers = lib.filterAttrs (name: _: name != config.networking.hostName) machines;
in
{
  services.syncthing = {
    enable = true;
    user = "aidan";
    dataDir = "/home/aidan";
    openDefaultPorts = false;
    guiAddress = "127.0.0.1:8384";
    overrideDevices = false;
    overrideFolders = false;
    settings = {
      devices = lib.mapAttrs (_: peer: {
        id = peer.syncthingId;
        addresses = [
          "tcp://${peer.tailscaleIp}:22000"
          "quic://${peer.tailscaleIp}:22000"
        ];
      }) peers;
      options = {
        localAnnounceEnabled = false;
        globalAnnounceEnabled = false;
        relaysEnabled = false;
        natEnabled = false;
        urAccepted = -1;
      };
    };
  };
}
