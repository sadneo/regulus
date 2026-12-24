# Waka only: nix eval --impure --json --file checks/networking.nix --apply 'checks: checks.waka'
let
  flake = builtins.getFlake (toString ../.);
  check =
    host: profile: c:
    let
      paranoid = profile == "paranoid";
    in
    assert c.regulus.networking.profile == profile;
    assert c.environment.etc."networking-profile".text == profile + "\n";
    assert c.networking.firewall.enable;
    assert c.networking.nftables.enable;
    assert builtins.hasAttr "network-security" c.networking.nftables.tables == paranoid;
    assert builtins.hasAttr "harden-physical-link-dns" c.systemd.services == paranoid;
    assert builtins.hasAttr "tailscale-dns-exception" c.systemd.services == paranoid;
    assert (c.networking.networkmanager.dispatcherScripts != [ ]) == paranoid;
    assert c.services.resolved.settings.Resolve.DNSOverTLS == paranoid;
    assert c.services.resolved.settings.Resolve.Domains == (if paranoid then [ "~." ] else [ ]);
    assert c.services.tailscale.enable;
    assert !c.services.openssh.settings.PasswordAuthentication;
    assert c.services.syncthing.guiAddress == "127.0.0.1:8384";
    assert c.programs.wireshark.enable;
    assert c.networking.hostName == host;
    c.system.build.toplevel.drvPath;
in
builtins.listToAttrs (
  map
    (host: {
      name = host;
      value =
        let
          parent = flake.nixosConfigurations.${host}.config;
          specialisations =
            if host == "waka" then
              [ "paranoid" ]
            else
              [
                "paranoid"
                "sensible"
              ];
        in
        assert builtins.attrNames parent.specialisation == specialisations;
        builtins.mapAttrs (profile: child: check host profile child.configuration) parent.specialisation
        // {
          default = check host "sensible" parent;
        };
    })
    [
      "babel"
      "waka"
    ]
)
