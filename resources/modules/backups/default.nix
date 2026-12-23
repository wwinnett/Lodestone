# Backups on Lilac: hourly btrfs snapshots (Orchard, Postgres) + a nightly database dump.
# Snapshots live on the same disk: they undo mistakes, they don't survive the disk.
{...}: {
  services.btrbk.instances.lilac = {
    onCalendar = "hourly";
    settings = {
      timestamp_format = "long";
      snapshot_preserve_min = "2d"; # everything from the last two days
      snapshot_preserve = "48h 14d 8w"; # then hourly for 2 days, daily for 2 weeks, weekly for 2 months
      volume."/storage/Lilac" = {
        snapshot_dir = "snapshots";
        subvolume = {
          Orchard = {};
          postgresql = {};
        };
      };
    };
  };
  systemd.tmpfiles.rules = ["d /storage/Lilac/snapshots 0755 root root -"];

  services.postgresqlBackup = {
    enable = true;
    backupAll = true;
    location = "/storage/Lilac/backups/postgresql";
    startAt = "*-*-* 03:15:00";
    compression = "zstd";
  };
}
