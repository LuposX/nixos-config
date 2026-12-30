{config, ...}: let
  domain = config.var.domain;
in {
  users.groups.glance = {};
  users.users.glance = {
    isSystemUser = true;
    group = "glance";
  };

  services.glance = {
    enable = true;
    settings = {
      theme.contrast-multiplier = 1.3;
      pages = [
        {
          hide-desktop-navigation = true;
          columns = [
            {
              size = "small";
              widgets = [
                {
                  type = "clock";
                  hour-format = "24h";
                }
                {
                  type = "rss";
                  title = "Philosophy";
                  collapse-after = 4;
                  style = "vertical-list";
                  feeds = [
                    {
                      url = "http://philosophybreak.com/rss.xml";
                      title = "Philosophy Break";
                    }
                    {
                      url = "https://1000wordphilosophy.com/feed/";
                      title = "1000 Word Philosophy";
                    }
                    {
                      url = "https://www.thecollector.com/philosophy/rss/";
                      title = "The Collector";
                    }
                  ];
                }
              ];
            }
            {
              size = "full";
              widgets = [
                # Search stays at the top by default
                {
                  type = "search";
                  search-engine = "duckduckgo";
                  new-tab = true;
                }

                # Domain service monitors
                {
                  type = "group";
                  widgets = [
                    {
                      type = "monitor";
                      title = "Services";
                      cache = "1m";
                      sites = [
                        {
                          title = "Vaultwarden";
                          url = "https://vault.${domain}";
                          icon = "si:bitwarden";
                        }
                        {
                          title = "Tandoor";
                          url = "https://tandoor.${domain}";
                          icon = "si:mealie";
                        }
                        {
                          title = "Miniflux";
                          url = "https://miniflux.${domain}";
                          icon = "auto-invert di:miniflux";
                        }
                        {
                          title = "Syncthing";
                          url = "https://syncthing.${domain}";
                          icon = "si:syncthing";
                        }
                        {
                          title = "Paperless";
                          url = "https://paper.${domain}";
                          icon = "sh:paperless-ngx";
                        }
                        {
                          title = "Immich";
                          url = "https://immich.${domain}";
                          icon = "si:immich";
                        }
                        {
                          title = "ActualBudget";
                          url = "https://money.${domain}";
                          icon = "si:actualbudget";
                        }
                      ];
                    }
                    {
                      type = "monitor";
                      title = "*arr-movies";
                      cache = "1m";
                      sites = [
                        {
                          title = "Jellyfin";
                          url = "https://jellyfin.${domain}";
                          icon = "si:jellyfin";
                        }
                        {
                          title = "Jellyseerr";
                          url = "https://request.${domain}";
                          icon = "si:odysee";
                        }
                        {
                          title = "Jellystats";
                          url = "https://jellystat.${domain}";
                          icon = "auto-invert https://cdn.jsdelivr.net/gh/selfhst/icons/png/jellystat.png";
                        }
                        {
                          title = "Radarr";
                          url = "https://radarr.${domain}";
                          icon = "si:radarr";
                        }
                        {
                          title = "Sonarr";
                          url = "https://sonarr.${domain}";
                          icon = "si:sonarr";
                        }
                        {
                          title = "Prowlarr";
                          url = "https://prowlarr.${domain}";
                          icon = "si:podcastindex";
                        }
                        {
                          title = "qBittorrent";
                          url = "https://torrent.${domain}";
                          icon = "sh:qbittorrent";
                        }
                        {
                          title = "Bazarr";
                          url = "https://bazarr.${domain}";
                          icon = "sh:bazarr";
                        }
                      ];
                    }
                    {
                      type = "monitor";
                      title = "*arr-books";
                      cache = "1m";
                      sites = [
                        {
                          title = "Audiobookshelve";
                          url = "https://audiobook.${domain}";
                          icon = "si:audiobookshelf";
                        }
                        {
                          title = "Calibre";
                          url = "https://calibre.${domain}";
                          icon = "sh:calibre";
                        }
                        {
                          title = "qBittorrent";
                          url = "https://read_torrent.${domain}";
                          icon = "sh:qbittorrent";
                        }
                        {
                          title = "MyAnonaMouse";
                          url = "https://www.myanonamouse.net";
                          icon = "sh:cwa-book-downloader.png";
                        }
                        {
                          title = "ReadMeABook";
                          url = "https://readmeabook.${domain}";
                          icon = "sh:readmeabook";
                        }
                        {
                          title = "ebook2audiobook";
                          url = "https://ebook2audiobook.${domain}";
                          icon = "si:book";
                        }
                        {
                          title = "Prowlarr";
                          url = "https://prowlarrbook.${domain}";
                          icon = "si:podcastindex";
                        }
                      ];
                    }
                    {
                      type = "monitor";
                      title = "System";
                      cache = "1m";
                      sites = [
                        {
                          title = "Proxmox";
                          url = "https://prox.${domain}";
                          icon = "si:proxmox";
                        }
                        {
                          title = "Gotify";
                          url = "https://gotify.${domain}";
                          icon = "sh:gotify";
                        }
                        {
                          title = "Wireguard";
                          url = "https://wg.${domain}";
                          icon = "si:wireguard";
                        }
                        {
                          title = "Netbird";
                          url = "https://app.netbird.io/peers";
                          icon = "sh:netbird";
                        }
                        {
                          title = "NAS";
                          url = "https://nas.${domain}";
                          icon = "si:openmediavault";
                        }
                        {
                          title = "Adguard";
                          url = "https://adguard.${domain}";
                          icon = "si:adguard";
                        }
                        {
                          title = "I2PD";
                          url = "https://i2pd-web.${domain}";
                          icon = "di:i2pd";
                        }
                        {
                          title = "Grafana";
                          url = "https://grafana.${domain}";
                          icon = "si:grafana";
                        }
                        {
                          title = "Prometheus";
                          url = "https://prometheus.${domain}";
                          icon = "si:prometheus";
                        }
                        {
                          title = "KVM";
                          url = "https://kvm.${domain}";
                          icon = "sh:pikvm-dark";
                        }
                        {
                          title = "Switch";
                          url = "https://switch.${domain}";
                          icon = "sh:switch";
                        }
                        {
                          title = "Shelly Plug";
                          url = "https://shellyplug.${domain}";
                          icon = "si:shelly";
                        }
                      ];
                    }
                  ];
                }

                # Server stats
                {
                  type = "server-stats";
                  servers = [
                    {
                      type = "local";
                      name = "prohairesis";
                    }
                  ];
                }

                # Bookmarks at the bottom
                {
                  type = "bookmarks";
                  groups = [
                    {
                      title = "Socials";
                      same-tab = false;
                      color = "200 50 50";
                      links = [
                        {
                          title = "ProtonMail";
                          url = "https://proton.me/mail";
                        }
                        {
                          title = "Github";
                          url = "https://github.com";
                        }
                      ];
                    }
                    {
                      title = "Docs";
                      same-tab = false;
                      color = "200 50 50";
                      links = [
                        {
                          title = "Nixpkgs repo";
                          url = "https://github.com/NixOS/nixpkgs";
                        }
                        {
                          title = "Hyprland wiki";
                          url = "https://wiki.hyprland.org/";
                        }
                        {
                          title = "Search NixOS";
                          url = "https://search.nixos.org/packages";
                        }
                        {
                          title = "Search HomeManager";
                          url = "https://home-manager-options.extranix.com/";
                        }
                      ];
                    }
                    {
                      title = "Homelab";
                      same-tab = false;
                      color = "100 50 50";
                      links = [
                        {
                          title = "Router";
                          url = "http://192.168.12.1/";
                        }
                      ];
                    }
                    {
                      title = "Misc";
                      same-tab = false;
                      links = [
                        {
                          title = "Svgl";
                          url = "https://svgl.app/";
                        }
                        {
                          title = "Excalidraw";
                          url = "https://excalidraw.com/";
                        }
                        {
                          title = "Cobalt (Downloader)";
                          url = "https://cobalt.tools/";
                        }
                        {
                          title = "Mazanoke (Image optimizer)";
                          url = "https://mazanoke.com/";
                        }
                      ];
                    }
                  ];
                }
              ];
            }
            {
              size = "small";
              widgets = [
                {
                  type = "weather";
                  location = "Karlsruhe, Germany";
                }
                {
                  type = "calendar";
                  first-day-of-week = "monday";
                }
                {
                  # AdGuard Home on this host, see server-modules/adguard.nix
                  type = "dns-stats";
                  service = "adguard";
                  url = "http://127.0.0.1:3000";
                  username = "admin";
                  password = {_secret = config.sops.secrets.adguard-pwd.path;};
                }
              ];
            }
          ];
          name = "Home";
        }
      ];
      server = {
        host = "0.0.0.0";
        port = 5678;
      };
    };
  };

  networking.firewall.allowedTCPPorts = [5678];
}
