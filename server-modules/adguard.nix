{
  config,
  lib,
  pkgs,
  ...
}: let
  domain = config.var.domain;
  port = 3000;
  # Pinned to this Pi by a DHCP reservation, see server-modules/raspberry.nix
  lanAddress = "192.168.12.100";
  # Stable home-only (ULA) address: the FRITZ!Box's prefix + the Pi's MAC
  lanAddress6 = "fd0e:dc8b:4eb6:0:ba27:ebff:fe84:73a0";
in {
  # AdGuard Home: ad-blocking DNS server for the home network.
  # Devices ask the FRITZ!Box, which forwards to this Pi and falls back to
  # AdGuard's public ad-blocking resolver (94.140.14.14), so the internet
  # keeps working when the Pi is down.
  services.adguardhome = {
    enable = true;

    # Fully declarative: changes made in the web UI are lost on restart.
    mutableSettings = false;

    settings = {
      # Only reachable through nginx on this host.
      http.address = "127.0.0.1:${toString port}";

      # The hash is filled in at service start from the adguard-pwd secret.
      users = [
        {
          name = "admin";
          password = "@ADMIN_HASH@";
        }
      ];

      dns = {
        # Not 0.0.0.0: NetBird's own resolver already listens on port 53 of
        # its interface, a wildcard bind would clash with it.
        bind_hosts = [lanAddress lanAddress6 "127.0.0.1"];
        port = 53;
        upstream_dns = ["https://dns.quad9.net/dns-query"];
        bootstrap_dns = ["9.9.9.9" "149.112.112.112"];
        # Plain DNS in case DoH fails, e.g. wrong clock after a power loss
        # (the Pi has no hardware clock).
        fallback_dns = ["9.9.9.9" "149.112.112.112"];
        # The default limit applies per /24, i.e. to the whole LAN together.
        ratelimit = 0;
        cache_size = 4194304;
        # Answer from an expired cache entry right away, refresh it afterwards.
        cache_optimistic = true;
        # The FRITZ!Box forwards to this server, so never ask it back (loop).
        use_private_ptr_resolvers = false;
      };

      # One moderate list, large ones are what eats the memory of the 1GB Pi.
      filters = [
        {
          enabled = true;
          id = 1;
          name = "AdGuard DNS filter";
          url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_1.txt";
        }
      ];

      # Keep little history, it is written to the SD card.
      querylog = {
        enabled = true;
        interval = "24h";
      };
      statistics = {
        enabled = true;
        interval = "168h";
      };
    };
  };

  # Let AdGuard bind its addresses even while they are not assigned yet, else
  # a late or missing IPv6 address would keep the whole DNS server down.
  boot.kernel.sysctl = {
    "net.ipv4.ip_nonlocal_bind" = 1;
    "net.ipv6.ip_nonlocal_bind" = 1;
  };

  systemd.services.adguardhome = {
    # lanAddress comes from DHCP, so wait for it.
    after = ["network-online.target"];
    wants = ["network-online.target"];
    environment.GOMEMLIMIT = "150MiB";
    serviceConfig.LoadCredential = "admin-password:${config.sops.secrets.adguard-pwd.path}";
    preStart = lib.mkAfter ''
      hash=$(tr -d '\n' < "$CREDENTIALS_DIRECTORY/admin-password" \
        | ${pkgs.apacheHttpd}/bin/htpasswd -niBC 10 admin | head -n 1 | cut -d: -f2)
      [ -n "$hash" ] || { echo "could not hash the admin password" >&2; exit 1; }
      # No sed -i: it calls fchown, which the unit's SystemCallFilter kills.
      sed "s|@ADMIN_HASH@|$hash|" "$STATE_DIRECTORY/AdGuardHome.yaml" > "$STATE_DIRECTORY/AdGuardHome.yaml.tmp"
      mv "$STATE_DIRECTORY/AdGuardHome.yaml.tmp" "$STATE_DIRECTORY/AdGuardHome.yaml"
    '';
  };

  services.nginx.virtualHosts."adguard.${domain}" = {
    useACMEHost = domain;
    forceSSL = true;
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString port}";
      recommendedProxySettings = true;
    };
  };

  networking.firewall.allowedTCPPorts = [53];
  networking.firewall.allowedUDPPorts = [53];
}
