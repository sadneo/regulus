# Networking and network-facing services. Always active on every machine.
#
# `regulus.networking.profile` selects the policy (see docs/features/network-profiles.md).
# `regulus.networking.specialisations` selects the additional boot entries.
{
  config,
  lib,
  ...
}:

let
  profiles = [
    "paranoid"
    "sensible"
  ];
in
{
  imports = [
    ./profiles/paranoid.nix
    ./profiles/sensible.nix
    ./diagnostics.nix
    ./ssh.nix
    ./tailscale.nix
    ./remote-desktop.nix
    ./syncthing.nix
    ./wake-on-lan.nix
  ];

  options.regulus.networking = {
    profile = lib.mkOption {
      type = lib.types.enum profiles;
      default = "paranoid";
      description = "Networking policy: paranoid (strict DNS and outbound filtering) or sensible.";
    };
    specialisations = lib.mkOption {
      type = lib.types.listOf (lib.types.enum profiles);
      default = profiles;
      description = "Networking profiles to build as additional boot entries.";
    };
  };

  config = {
    environment.etc."networking-profile".text = config.regulus.networking.profile + "\n";

    specialisation = lib.genAttrs config.regulus.networking.specialisations (profile: {
      configuration = {
        regulus.networking.profile = lib.mkForce profile;
        system.nixos.tags = [ profile ];
      };
    });

    # Throwing this in here for torrenting at SBU
    services.cloudflare-warp.enable = true;

    networking = {
      networkmanager = {
        enable = true;
        dns = "systemd-resolved";
      };
      modemmanager.enable = false;
      nftables.enable = true;
      firewall = {
        enable = true;
        backend = "nftables";
        trustedInterfaces = [ "tailscale0" ];
        allowedUDPPorts = [ config.services.tailscale.port ];
        allowedTCPPorts = [ ];
      };
    };
    services.resolved.enable = true;
    services.avahi = {
      enable = false;
      settings.publish.disable-publishing = true;
    };
  };
}
