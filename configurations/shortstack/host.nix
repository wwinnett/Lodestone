# The host: everything runs here, against the real Orchard.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.profiles.shortstack;
  p = cfg.ports;
  toScratch = {
    environment.TMPDIR = cfg.scratch;
    serviceConfig.ReadWritePaths = [cfg.scratch];
  };
in {
  config = lib.mkIf (cfg.enable && cfg.role == "host") {
    # DDS: files, routes, the ledger. Outposts' Pokedex may reach it on the tailnet.
    services.dodo-delivery-service = {
      enable = true;
      orchard = cfg.orchard;
      device = lib.mkDefault (lib.toLower config.networking.hostName);
      listen = "0.0.0.0:${toString p.dds}";
      calibreIntake = true;
      autoAdopt = {
        enable = true; # only the host adopts
        types = lib.mkDefault ["paper"];
        batch = lib.mkDefault 20;
      };
    };
    systemd.services.dodo-delivery-service = lib.recursiveUpdate toScratch {
      environment = {
        DDS_WELL_URL = "http://127.0.0.1:${toString p.well}";
        GUNICORN_CMD_ARGS = "--timeout 300"; # a long answer from the Mac takes a while
      };
      # DDS may steer the TV player (its socket belongs to group tv)
      serviceConfig.SupplementaryGroups =
        lib.mkIf (config.ecosystem.tvPlayer.enable or false) ["tv"];
    };
    systemd.services.dds-adopt = toScratch;
    systemd.services.dds-adopt-night = toScratch;
    environment.sessionVariables.DDS_WELL_URL = "http://127.0.0.1:${toString p.well}";

    # The Well: the index, the nightly run, and search for DDS (here and on outposts).
    services.well = {
      enable = true;
      orchard = cfg.orchard;
      server = {
        enable = true;
        host = "0.0.0.0";
        port = p.well;
        openFirewall = true;
      };
    };

    # Pokedex: the front end. Plain http on the tailnet; https with cfg.https.
    services.pokedex = {
      enable = true;
      listen = "0.0.0.0:${toString p.pokedex}";
      ddsUrl = "http://127.0.0.1:${toString p.dds}";
    };

    # Calibre (books) and Anki (sync server) live with the library.
    services.calibre-server = {
      enable = true;
      libraries = ["${cfg.orchard}/51_information-sources/51-B_books"];
    };
    systemd.services.calibre-server = {
      environment = {
        TMPDIR = cfg.scratch;
        CALIBRE_TEMP_DIR = cfg.scratch;
      };
      unitConfig.RequiresMountsFor = [cfg.orchard];
    };
    ecosystem.anki.enable = true;

    # Gitea: the source of every flake input. (The small Nix cache joins it later.)
    ecosystem.gitea.enable = true;

    networking.firewall.interfaces.tailscale0.allowedTCPPorts =
      [p.dds p.pokedex] ++ lib.optional cfg.cache.enable cfg.cache.port;

    # The small cache: serves what outposts pushed into this store, signed.
    # Key (once): nix-store --generate-binary-cache-key <host>-1 /var/lib/secrets/harmonia.secret /var/lib/secrets/harmonia.pub
    services.harmonia.cache = lib.mkIf cfg.cache.enable {
      enable = true;
      signKeyPaths = ["/var/lib/secrets/harmonia.secret"];
      settings = {
        bind = "0.0.0.0:${toString cfg.cache.port}";
        priority = 30; # ahead of cache.nixos.org (40)
      };
    };

    systemd.services.shortstack-https = lib.mkIf cfg.https {
      description = "Shortstack: Pokedex over https on the tailnet";
      after = ["tailscaled.service" "pokedex.service"];
      wants = ["tailscaled.service"];
      wantedBy = ["multi-user.target"];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${config.services.tailscale.package}/bin/tailscale serve --bg --https=443 http://127.0.0.1:${toString p.pokedex}";
        ExecStop = "${config.services.tailscale.package}/bin/tailscale serve --https=443 off";
      };
    };
  };
}
