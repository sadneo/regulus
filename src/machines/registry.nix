# Facts about every machine: what other machines need to know, and hardware
# facts that features read instead of checking the hostname.
#
# Passed to all NixOS and Home Manager modules as the `machines` argument.
# Configuration only one machine cares about belongs in src/machines/<name>/.
#
#   role        "desktop" or "laptop".
#   monitors    Built-in or permanently attached outputs, primary first. Each
#               becomes part of a kanshi profile (src/home/features/sway.nix).
#   vncOutput   The output wayvnc serves.
#   wakeOnLan   Optional. The machine arms it on `interface`; every other
#               machine gets `wake-<name>`, which sends to `mac`. A LAN
#               broadcast: it works only from the same network, not over
#               Tailscale, and the BIOS must allow wake.
{
  babel = {
    tailscaleIp = "100.123.48.6";
    syncthingId = "E6GDDOS-HG2PGD3-PEUNBHX-2SUCR6C-L2VTNG2-IZY5D7V-GUNRYOH-HNONEA2";
    # aidan@babel; authorized for aidan on the other machines.
    sshKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGvEj3dnG0JBsnkj88Q78cO/gitN5z8y+SXbJqe1/rao";

    role = "desktop";
    monitors = [
      {
        name = "DP-1";
        mode = "2560x1440@279.961Hz";
        position = "0,0";
      }
      {
        name = "DP-2";
        mode = "1920x1080@60.000Hz";
        position = "2560,0";
      }
    ];
    # Created by ~/.config/sway/babel.conf, out of the mouse's reach.
    vncOutput = "HEADLESS-1";
    # Wi-Fi (wlo1) is 8c:b8:7e:b5:b1:de, but Wi-Fi wake is rarely supported.
    wakeOnLan = {
      interface = "enp6s0";
      mac = "04:7c:16:16:a8:e6";
    };
  };

  waka = {
    tailscaleIp = "100.102.207.114";
    syncthingId = "LSUPH7J-BLXGHMT-GGSANRI-3K3FP3O-ZU7WEBF-J7KQZJW-STBJH2D-YSEEEQO";
    # aidan@waka; also the key that manages secrets and Babel's git/backup users.
    sshKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIL15f9SCYfaJkL/lhPTB5ckvM149HV4UPH2tMpOit/bo";

    role = "laptop";
    # Docks and external monitors are profiles in src/machines/waka/home.nix.
    monitors = [
      {
        name = "eDP-1";
        mode = "1920x1080@60.012Hz";
        position = "0,0";
      }
    ];
    vncOutput = "eDP-1";
  };
}
