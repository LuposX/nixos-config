{ config, ... }: let
  domain = config.var.domain;
  port = 8080;
in {
  # Miniflux 2 (https://github.com/miniflux/v2) — minimalistic feed reader.
  # Miniflux 2 is PostgreSQL-only; the nixpkgs module provisions the local
  # database and role (services.postgresql.enable is set by the module).
  services.miniflux = {
    enable = true;

    # ADMIN_USERNAME / ADMIN_PASSWORD for the initial account. Only read while
    # the database has no users yet (CREATE_ADMIN=1, RUN_MIGRATIONS=1).
    adminCredentialsFile = config.sops.secrets.miniflux-admin-credentials.path;

    config = {
      # Only reachable from nginx on the same host.
      LISTEN_ADDR = "127.0.0.1:${toString port}";
      BASE_URL = "https://miniflux.${domain}";

      # TLS is terminated by nginx; mark session cookies Secure.
      HTTPS = 1;

      # Default 3: after 3 consecutive refresh errors a feed is permanently
      # excluded from every scheduler batch (the error count only resets on a
      # successful refresh, which can never happen again -> silent death
      # spiral, cost us two months of no updates after a DNS outage).
      # Higher limit keeps feeds in rotation through transient outages.
      POLLING_PARSING_ERROR_LIMIT = 10;

      # Off, because Miniflux only has one limit for everything and podcast
      # episodes must stay until listened to. The miniflux-expire-unread job
      # below applies the 180-day limit to everything without audio.
      CLEANUP_ARCHIVE_UNREAD_DAYS = -1;
    };
  };

  # Marks entries read that were left unread for 180 days after being fetched
  # (Miniflux then removes them with its normal cleanup of read entries).
  # Skips starred entries and anything with audio, i.e. podcast episodes.
  systemd.services.miniflux-expire-unread = {
    description = "Expire old unread Miniflux articles, keeping podcasts";
    after = ["postgresql.service" "miniflux.service"];
    requires = ["postgresql.service"];
    serviceConfig = {
      Type = "oneshot";
      User = "postgres"; # peer auth on the local socket
    };
    script = ''
      ${config.services.postgresql.package}/bin/psql -X -v ON_ERROR_STOP=1 -d miniflux \
        -f ${./miniflux-expire-unread.sql}
    '';
  };

  systemd.timers.miniflux-expire-unread = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
      RandomizedDelaySec = "15m";
    };
  };
}
