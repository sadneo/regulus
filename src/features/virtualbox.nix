{ config, lib, ... }:

{
  options.regulus.virtualbox.enable = lib.mkEnableOption "the VirtualBox host";

  config = lib.mkIf config.regulus.virtualbox.enable {
    virtualisation.virtualbox.host.enable = true;
    virtualisation.virtualbox.host.enableExtensionPack = true;
    users.users.aidan.extraGroups = [ "vboxusers" ];
  };
}
