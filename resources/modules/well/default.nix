# The Well's database: Postgres + pgvector, database "well" owned by user "well".
# tarobutter may connect as "well" over the local socket (peer auth through an ident map).
{
  config,
  lib,
  ...
}: let
  pg = config.services.postgresql;
in {
  config = lib.mkIf config.services.well.enable {
    services.postgresql = {
      enable = true;
      extensions = ps: [ps.pgvector];
      ensureDatabases = ["well"];
      ensureUsers = [
        {
          name = "well";
          ensureDBOwnership = true;
        }
      ];
      identMap = lib.mkAfter ''
        well  tarobutter  well
        well  well        well
      '';
      authentication = lib.mkBefore ''
        local  well  well  peer  map=well
      '';
    };

    users.users.well = {
      isSystemUser = true;
      group = "well";
    };
    users.groups.well = {};

    # pgvector has to be created by a superuser, once per database
    systemd.services.well-db-setup = {
      description = "Well: pgvector in the well database";
      after = ["postgresql.service" "postgresql-setup.service"];
      requires = ["postgresql.service"];
      wantedBy = ["multi-user.target"];
      serviceConfig = {
        Type = "oneshot";
        User = "postgres";
        RemainAfterExit = true;
      };
      script = ''${pg.package}/bin/psql -d well -c "CREATE EXTENSION IF NOT EXISTS vector"'';
    };
  };
}
