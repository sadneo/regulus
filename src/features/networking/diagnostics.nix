# Network diagnostic tools, installed in every profile. They were the
# `debug` profile's tools; the profile itself (firewall off) is gone.
# Wireshark capture permission needs a new login to take effect.
{ pkgs, ... }:

{
  programs.wireshark.enable = true;
  users.users.aidan.extraGroups = [ "wireshark" ];

  environment.systemPackages = with pkgs; [
    bind
    ldns
    knot-dns
    iproute2
    iputils
    traceroute
    mtr
    fping
    arping
    tcpdump
    wireshark
    ngrep
    nmap
    netcat-openbsd
    socat
    hping
    iperf3
    iftop
    nethogs
    bmon
    ethtool
    iw
    wavemon
    util-linux
    curl
    wget
    openssl
    testssl
    nftables
    iptables
    conntrack-tools
    lsof
    strace
    avahi
  ];
}
