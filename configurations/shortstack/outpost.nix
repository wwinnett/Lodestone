# An outpost: its own Pokedex, the host's DDS and Well while the host is reachable.
# Its own DDS and Well are switched on when needed (offline, or to work locally):
#
#   profiles.shortstack.outpost = { dds = true; well = true; };
#
# Outposts never adopt: filing into the Orchard is the host's job.
{ config, lib, pkgs, inputs, ... }:
let
  cfg = config.profiles.shortstack;
  p = cfg.ports;
  hostUrl = port: "http://${cfg.host}:${toString port}";
  local = port: "http://127.0.0.1:${toString port}";
  system = pkgs.stdenv.hostPlatform.system;
  useCache = cfg.cache.enable && cfg.cache.publicKey != "";
  # What only we build: cache.nixos.org has everything else.
  ownPackages = [
    config.services.pokedex.package
    config.services.well.package
    inputs.dodo-delivery-service.packages.${system}.default
  ];
  push = pkgs.writeShellApplication {
    name = "shortstack-push";
    runtimeInputs = [ config.nix.package pkgs.openssh ];
    text = ''
      # Copy our own packages (and any store paths given) to the host's cache.
      # -s: the host fetches the rest from cache.nixos.org itself, not over SSH.
      nix copy -s --to "ssh-ng://${cfg.host}" ${lib.concatStringsSep " " (map toString ownPackages)} "$@"
      echo "pushed to ${cfg.host}"
    '';
  };
in
{
  options.profiles.shortstack.outpost = {
    dds = lib.mkEnableOption "this outpost's own DDS (Pokedex then uses it instead of the host's)";
    well = lib.mkEnableOption "this outpost's own Well (an index of this machine's Orchard)";
  };

  config = lib.mkIf (cfg.enable && cfg.role == "outpost") {
    services.pokedex = {
      enable = true;
      listen = "127.0.0.1:${toString p.pokedex}";
      ddsUrl = if cfg.outpost.dds then local p.dds else hostUrl p.dds;
    };

    services.dodo-delivery-service = lib.mkIf cfg.outpost.dds {
      enable = true;
      orchard = cfg.orchard;
      device = lib.mkDefault (lib.toLower config.networking.hostName);
      listen = "127.0.0.1:${toString p.dds}";
    };
    systemd.services.dodo-delivery-service = lib.mkIf cfg.outpost.dds {
      environment = {
        DDS_WELL_URL = if cfg.outpost.well then local p.well else hostUrl p.well;
        GUNICORN_CMD_ARGS = "--timeout 300";
      };
    };

    services.well = lib.mkIf cfg.outpost.well {
      enable = true;
      orchard = cfg.orchard;
      server = { enable = true; port = p.well; };     # 127.0.0.1 only
    };

    # Fetch from the host's small cache first; skip it quickly when the host is away.
    nix.settings = lib.mkIf useCache {
      extra-substituters = [ "http://${cfg.host}:${toString cfg.cache.port}" ];
      extra-trusted-public-keys = [ cfg.cache.publicKey ];
      connect-timeout = 5;
      fallback = true;
    };
    environment.systemPackages = lib.optional cfg.cache.enable push;

    # The command line (dds, a dev DDS from the repo) finds the host's Well by default.
    environment.sessionVariables.DDS_WELL_URL = if cfg.outpost.well then local p.well else hostUrl p.well;
  };
}
