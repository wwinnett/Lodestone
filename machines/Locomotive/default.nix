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
    self.nixosModules.anki
    # self.nixosModules.mailroom
    self.nixosModules.dodo-delivery-service
    # self.nixosModules.homepage # <- #TODO Remove the module itself or repurpose into extending mailroom
    self.nixosModules.gitea
    self.nixosModules.pihole
    self.nixosModules.backups

    inputs.well.nixosModules.default
    self.nixosModules.well # Lodestone: the Postgres database for the Well

    self.nixosModules.live
    # self.ecosystem.monitoring
  ];

  storage.alwaysMounted = ["Lilac"];
  services.calibre-server = {
    enable = true;
    libraries = ["/storage/Lilac/Orchard/51_information-sources/51-B_books"];
  };

  services.well = {
    enable = true;
    orchard = "/storage/Lilac/Orchard";
    # While the library is filling in, run every hour so it catches the Mac whenever it's awake:
    schedule = "hourly";
    server = {
      enable = true;
      host = "0.0.0.0";
      openFirewall = true;
    };
    minutes = 25;
    # Later, once caught up: schedule = "*-*-* 01:30:00"; minutes = 180;
  };
  systemd.services."u9fs@".unitConfig.RequiresMountsFor = ["/storage/Lilac"];

  services.postgresql.dataDir = "/storage/Lilac/postgresql/${config.services.postgresql.package.psqlSchema}";
  systemd.services.postgresql.unitConfig.RequiresMountsFor = ["/storage/Lilac"];

  services.dodo-delivery-service = {
    enable = true;
    orchard = "/storage/Lilac/Orchard";
    device = "locomotive";
    calibreIntake = true;
    autoAdopt = {
      enable = true;
      types = ["paper"]; # immediate, 10 at a time
      night.types = [
        #"book"
      ]; # 20 an hour, 01:00–04:00: about 80 a night
      batch = 20;
    };
  };

  systemd.services.dodo-delivery-service = {
    environment.TMPDIR = "/storage/Lilac/tmp";
    serviceConfig.ReadWritePaths = ["/storage/Lilac/tmp"];
  };
  systemd.services.dds-adopt = {
    environment.TMPDIR = "/storage/Lilac/tmp";
    serviceConfig.ReadWritePaths = ["/storage/Lilac/tmp"];
  };
  systemd.services.dds-adopt-night = {
    environment.TMPDIR = "/storage/Lilac/tmp";
    serviceConfig.ReadWritePaths = ["/storage/Lilac/tmp"];
  };

  # Big uploads go to disk, not RAM (/tmp is a tmpfs on Locomotive)
  systemd.tmpfiles.rules = [
    "d /storage/Lilac/tmp 1777 root root 7d"
    "d /storage/Lilac/postgresql 0700 postgres postgres -"
  ];

  systemd.services.calibre-server = {
    environment = {
      TMPDIR = "/storage/Lilac/tmp";
      CALIBRE_TEMP_DIR = "/storage/Lilac/tmp";
    };
    unitConfig.RequiresMountsFor = ["/storage/Lilac"];
  };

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
