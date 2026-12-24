{ config, lib, ... }:

{
  options.regulus.onepassword.enable = lib.mkEnableOption "the 1Password CLI and desktop app";

  config = lib.mkIf config.regulus.onepassword.enable {
    programs._1password.enable = true;
    programs._1password-gui = {
      enable = true;
      polkitPolicyOwners = [ "aidan" ];
    };
  };
}
