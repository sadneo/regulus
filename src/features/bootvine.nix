# bootvine: a live tree of systemd's boot and shutdown jobs on the console.
# It starts in the (systemd) initrd. If a boot goes wrong, pick the previous
# generation in GRUB.
{
  config,
  lib,
  ...
}:

{
  options.regulus.bootvine.enable = lib.mkEnableOption "the bootvine boot animation";

  config = lib.mkIf config.regulus.bootvine.enable {
    services.bootvine.enable = true;
  };
}
