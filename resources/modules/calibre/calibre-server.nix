# calibre-server.nix: on the machine that holds the library
{
  config,
  lib,
  ...
}: {
  services.calibre-server = {
    enable = lib.mkDefault false;
    user = "calibre";
    group = "calibre";
    libraries = ["/storage/Lilac/Orchard/51_information-sources/51-B_books"];
    port = 2111;
    openFirewall = false; # reach it over Tailscale instead
    extraFlags = ["--enable-local-write"]; # dds on this machine may add books, no login
  };
  systemd.services.calibre-server = {
    unitConfig.RequiresMountsFor = ["/storage/Lilac"];
    serviceConfig.MemoryMax = "1G"; # a huge book can only take down Calibre, not the Pi
  };

  networking.firewall.interfaces."tailscale0".allowedTCPPorts = [2111];
}
