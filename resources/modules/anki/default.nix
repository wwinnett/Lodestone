#### Anki sync server, for Anki on Loom, AnkiDroid and AnkiMobile.
#### Clients use: http://100.106.125.87:3111/   (later: http://anki.platatoo.com/)
#### On where ecosystem.anki.enable is set (the Shortstack host sets it).
{
  config,
  lib,
  pkgs,
  ...
}: {
  options.ecosystem.anki.enable = lib.mkEnableOption "the Anki sync server";

  config = lib.mkIf config.ecosystem.anki.enable {
    services.anki-sync-server = {
      enable = true;
      address = "0.0.0.0"; # reachable on the tailnet; the firewall keeps it there
      port = 3111;
      users = [
        {
          username = "willow";
          passwordFile = "/var/lib/secrets/anki-willow"; # root-only file, never in the Nix store
        }
      ];
    };

    networking.firewall.interfaces."tailscale0".allowedTCPPorts = [3111];

    # Later, once Pi-hole resolves anki.platatoo.com: address = "127.0.0.1" and this site.
    services.nginx.virtualHosts."anki.platatoo.com" = {
      listen = [
        {
          addr = "0.0.0.0";
          port = 80;
        }
      ];
      locations."/".proxyPass = "http://127.0.0.1:3111";
    };

    # Nightly copy of the collections to Lilac (the SD card is the only other copy).
    systemd.services.anki-backup = {
      description = "Copy Anki sync data to Lilac";
      unitConfig.RequiresMountsFor = ["/storage/Lilac"];
      serviceConfig.Type = "oneshot";
      script = ''
        dest=/storage/Lilac/Backups/anki/$(date +%F)
        mkdir -p "$dest"
        ${pkgs.rsync}/bin/rsync -a /var/lib/private/anki-sync-server/ "$dest/"
        ls -1d /storage/Lilac/Backups/anki/*/ | head -n -14 | xargs -r rm -rf   # keep two weeks
      '';
    };
    systemd.timers.anki-backup = {
      wantedBy = ["timers.target"];
      timerConfig = {
        OnCalendar = "03:30";
        Persistent = true;
      };
    };
  };
}
