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
    # self.nixosModules.mailroom
    # self.nixosModules.homepage # <- #TODO Remove the module itself or repurpose into extending mailroom
    self.nixosModules.gitea
    self.nixosModules.pihole
    self.nixosModules.backups
    # self.nixosModules.shortstack # DDS + Pokedex + the Well, Calibre, Anki

    self.nixosModules.live
    # self.ecosystem.monitoring
  ];

  ## Shortstack: this is the host (the full brain).
  profiles.shortstack = {
    enable = true;
    role = "host";
    orchard = "/storage/Lilac/Orchard";
    scratch = "/storage/Lilac/tmp"; # big uploads go to disk, not RAM (/tmp is a tmpfs here)
    # https = true;   # after turning on HTTPS certificates in the Tailscale admin console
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
