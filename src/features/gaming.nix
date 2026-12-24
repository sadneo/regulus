{ config, lib, ... }:

{
  options.regulus.gaming.enable = lib.mkEnableOption "Steam, gamescope and gaming peripherals";

  config = lib.mkIf config.regulus.gaming.enable {
    programs.steam.enable = true;

    programs.gamescope = {
      enable = true;
      # Supposed to help with smooth frame pacing / RT scheduling, has a bug with
      # Steam right now. Tripwire: gamescope (checks/tripwire-list.nix).
      capSysNice = false;
    };

    # Gaming mouse configuration (piper is installed by Home Manager).
    services.ratbagd.enable = true;
  };
}
