# Every feature is always imported. Importing one changes nothing by itself:
# each is turned on with its `regulus.<feature>.enable` option, so modes can
# also turn features off. Networking is the exception: it is always active and
# selects behaviour through `regulus.networking.profile`.
{
  imports = [
    ./desktop
    ./gaming.nix
    ./onepassword.nix
    ./protonvpn.nix
    ./containers.nix
    ./virtualbox.nix
    ./libvirt.nix
    ./llama-cpp.nix
    ./moonshine.nix
    ./bootvine.nix
    ./networking
    ./server
  ];
}
