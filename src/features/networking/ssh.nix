# Key-only SSH, reachable over Tailscale (the firewall trusts tailscale0 and
# opens nothing else). Allowed users are added per machine.
{
  services.openssh = {
    enable = true;
    openFirewall = false;
    settings = {
      PubkeyAuthentication = true;
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      X11Forwarding = false;
      AllowAgentForwarding = false;
      AllowTcpForwarding = "yes";
      UseDns = false;
      MaxAuthTries = 3;
      LoginGraceTime = "20s";
    };
  };
}
