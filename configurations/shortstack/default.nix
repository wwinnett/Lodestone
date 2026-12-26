# Shortstack: DDS (82) + Pokedex (81) + the Well (83), and the services that go with them.
#
#   profiles.shortstack = { enable = true; role = "host"; orchard = "/storage/Lilac/Orchard"; };   # Locomotive
#   profiles.shortstack = { enable = true; role = "outpost"; };                                    # Loom
#
# The host is the full brain: the Orchard everything is filed into, the Well's
# index, adopting, Calibre and Anki. An outpost has its own Pokedex and reaches
# the host when it can; its own DDS and Well are switched on when needed.
# The service modules themselves live in their repos; this file only decides
# which of them run here and how they find each other.
{
  config,
  lib,
  inputs,
  self,
  ...
}: let
  cfg = config.profiles.shortstack;
  port = lib.mkOption {type = lib.types.port;};
in {
  imports = [
    self.nixosModules.dodo-delivery-service
    inputs.well.nixosModules.default
    self.nixosModules.well # the Well's Postgres: on wherever services.well is
    inputs.pokedex.nixosModules.default
    self.nixosModules.anki # on only with ecosystem.anki.enable
    self.nixosModules.gitea # on only with ecosystem.gitea.enable
    ./host.nix
    ./outpost.nix
  ];

  options.profiles.shortstack = {
    enable = lib.mkEnableOption "Shortstack (DDS + Pokedex + the Well)";
    role = lib.mkOption {
      type = lib.types.enum ["host" "outpost"];
      description = "host: the full brain (one per tailnet). outpost: its own front end, the host when reachable.";
    };
    host = lib.mkOption {
      type = lib.types.str;
      default = "locomotive";
      description = "Where outposts find the host (a tailnet name).";
    };
    orchard = lib.mkOption {
      type = lib.types.str;
      default = "/storage/Orchard";
      description = "This machine's Orchard.";
    };
    scratch = lib.mkOption {
      type = lib.types.str;
      default = "/var/tmp";
      description = "Disk space for big temporary files (uploads, Calibre), so they stay out of RAM.";
    };
    ports = {
      dds = port // {default = 8095;};
      pokedex = port // {default = 8097;}; # 8096 is Jellyfin on Loom
      well = port // {default = 8098;};
    };
    cache = {
      enable = lib.mkEnableOption ''
        a small Nix binary cache on the host: outposts push the packages they build
        themselves (DDS, the Well, Pokedex) with `shortstack-push`, and fetch from it first'';
      port = port // {default = 5080;};
      publicKey = lib.mkOption {
        type = lib.types.str;
        default = "";
        example = "locomotive-1:AbCd…=";
        description = "The host's public signing key (/var/lib/secrets/harmonia.pub); outposts trust it.";
      };
    };
    https = lib.mkEnableOption ''
      serving Pokedex at https://<host>.<tailnet>.ts.net through `tailscale serve`
      (turn on HTTPS certificates in the Tailscale admin console first)'';
  };
  # DDS may steer the TV player (its socket belongs to group tv)
  systemd.services.dodo-delivery-service.serviceConfig.SupplementaryGroups =
    lib.mkIf config.ecosystem.tvPlayer.enable ["tv"];
}
