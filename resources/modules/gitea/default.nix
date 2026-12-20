#### Gitea
# resources/modules/gitea/default.nix
{
  config,
  pkgs,
  inputs,
  lib,
  ...
}: {
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [2222];

  services = {
    # Postgres for tracking
    postgresql = {
      enable = true;
      ensureDatabases = ["gitea"];
      ensureUsers = [
        {
          name = "gitea";
          ensureDBOwnership = true;
        }
        {name = "tarobutter";}
      ];
    };

    # Gitea configuration
    gitea = {
      enable = true;
      database = {
        type = "postgres";
        name = "gitea";
        user = "gitea";
        socket = "/run/postgresql";
      };
      settings.server = {
        HTTP_ADDR = "127.0.0.1";
        HTTP_PORT = 3030;
        # DOMAIN = "git.platatoo.com";
        ROOT_URL = "http://git.platatoo.com/";

        # Gitea's own SSH server for git over SSH (Tailscale only, see firewall)
        START_SSH_SERVER = true;
        SSH_PORT = 2222; # the port shown in clone URLs
        SSH_LISTEN_PORT = 2222; # the port it listens on
      };
    };

    ## Open on 3030
    nginx = {
      enable = true;
      virtualHosts."git.platatoo.com" = {
        listen = [
          {
            addr = "0.0.0.0";
            port = 80;
          }
        ];
        locations."/" = {
          proxyPass = "http://127.0.0.1:${toString config.services.gitea.settings.server.HTTP_PORT}";
          proxyWebsockets = true;
          recommendedProxySettings = true; # sets Host, X-Real-IP, X-Forwarded-* once
        };
      };
    };
  };
}
