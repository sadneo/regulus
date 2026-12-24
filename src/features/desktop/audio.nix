{ config, lib, ... }:

lib.mkIf config.regulus.desktop.enable {
  services.pipewire = {
    enable = true;
    audio.enable = true;
    wireplumber.enable = true;
    pulse.enable = true;
    alsa.enable = true;

    # Keep Bluetooth headsets on A2DP; never drop to the low-quality HFP profile.
    wireplumber.extraConfig = {
      "10-disable-hfp" = {
        "monitor.bluez.properties"."bluez5.roles" = [
          "a2dp_sink"
          "a2dp_source"
        ];
        "wireplumber.settings"."bluetooth.autoswitch-to-headset-profile" = false;
      };
    };
  };
}
