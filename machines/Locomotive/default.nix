## machines/Locomotive/default.nix
{
  inputs,
  pkgs,
  self,
  lib,
  config,
  ...
}: {
  imports = [
    ./hardware-configuration.nix
    ./configuration.nix

    self.nixosModules.go2rtc
    self.nixosModules.pihole
    self.nixosModules.backups
    self.nixosModules.live
    self.nixosModules.tv-player
  ];

  ## Shortstack: this is the host (the full brain).
  profiles.shortstack = {
    enable = true;
    role = "host";
    orchard = "/storage/Lilac/Orchard";
    scratch = "/storage/Lilac/tmp";
    https = true;
    cache = {
      enable = true;
      publicKey = "locomotive-1:jrTMP8eK17RUhNjDVaz8gLGxS66dFEu0EBGVLxnAMyk=";
    };
  };
  ecosystem.tvPlayer = {
    enable = true;
    controllers = ["tarobutter" "dds"];
  };

  services.well = {
    # While the library is filling in, run every hour so it catches the Mac whenever it's awake:
    schedule = "hourly";
    minutes = 25;
    # Later, once caught up: delete these two lines (nightly at 01:30, 180 minutes).
  };

  storage.alwaysMounted = ["Lilac"];
  systemd.services."u9fs@".unitConfig.RequiresMountsFor = ["/storage/Lilac"];

  services.postgresql.dataDir = "/storage/Lilac/postgresql/${config.services.postgresql.package.psqlSchema}";
  systemd.services.postgresql.unitConfig.RequiresMountsFor = ["/storage/Lilac"];

  systemd.tmpfiles.rules = [
    "d /storage/Lilac/tmp 1777 root root 7d"
    "d /storage/Lilac/postgresql 0700 postgres postgres -"
  ];

  users.users.syncthing.extraGroups = ["storage"];
  systemd.services.syncthing.serviceConfig.UMask = "0002";

  ## Profiles:
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = {inherit self;};
    users.tarobutter = {
      profiles.gaming.enable = lib.mkForce false;
      profiles.communications.enable = lib.mkForce false;
      profiles.development.enable = lib.mkForce false;
    };
  };

  ecosystem = {
    display.enable = false;
    users.tarobutter.enable = true;
  };

  powerManagement = {
    cpuFreqGovernor = "ondemand"; # clock up only when there's work
    cpufreq.max = 1200000; # kHz: 1.2 GHz, less heat; raise later with a fan
  };

  services.u9fs-server = {
    enable = true;
    tailscaleIP = "100.106.125.87";
    exportPath = "/storage/Lilac/Orchard";
    port = 4500;
  };

  services.journald = {
    storage = lib.mkForce "persistent";
    settings.Journal = {
      SystemMaxUse = "64M";
      SyncIntervalSec = "30s";
    };
  };

  hardware.enableRedistributableFirmware = true;
  nixpkgs.config.permittedInsecurePackages = [
    "openssl-1.1.1w"
  ];

  services = {
    getty.autologinUser = "tarobutter";
  };
  system.stateVersion = "25.11";
}
