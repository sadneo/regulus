{ config, lib, ... }:

{
  options.regulus.libvirt.enable = lib.mkEnableOption "the libvirt QEMU/KVM host";

  config = lib.mkIf config.regulus.libvirt.enable {
    virtualisation.libvirtd.enable = true;
    users.users.aidan.extraGroups = [ "libvirtd" ];

    # Libvirt's default NAT network serves DHCP and DNS on this bridge.
    networking.firewall.interfaces.virbr0 = {
      allowedTCPPorts = [ 53 ];
      allowedUDPPorts = [
        53
        67
      ];
    };
  };
}
