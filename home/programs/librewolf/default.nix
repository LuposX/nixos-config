# LibreWolf, configured declaratively.
# Replaces the previous Zen setup: same extensions, same profiles,
# self-hosted SearXNG (with instant answers + site ranking plugins) as
# default search engine.
{
  config,
  pkgs,
  ...
}: let
  domain = config.var.domain;

  # Own extension: sends YouTube/Twitch to a local podcast picker and social
  # media/news feeds to Miniflux. Bump "version" in detour/manifest.json when
  # changing it, otherwise LibreWolf keeps the installed copy.
  detour = pkgs.runCommand "detour.xpi" {nativeBuildInputs = [pkgs.zip];} ''
    cp -r ${./detour} src
    chmod -R u+w src
    cd src
    substituteInPlace manifest.json config.js --replace-fail "@miniflux@" "https://miniflux.${domain}"
    find . -exec touch -d "1980-01-01 00:00 UTC" {} +
    zip -qrX $out .
  '';
in {
  # Style both profiles; silences the stylix profileNames warning.
  # firefoxGnomeTheme injects stylix colors via userChrome/userContent.css.
  # Disabled: the firefox-gnome-theme chrome styling didn't work out.
  # Fonts/reader-mode still apply; re-enable with firefoxGnomeTheme.enable.
  stylix.targets.librewolf = {
    profileNames = ["default" "youtube"];
    firefoxGnomeTheme.enable = false;
  };

  programs.librewolf = {
    enable = true;

    # ---- POLICIES ----
    # Check about:policies#documentation for options.
    policies = let
      mkLockedAttrs = builtins.mapAttrs (_: value: {
        Value = value;
        Status = "locked";
      });

      mkPluginUrl = id: "https://addons.mozilla.org/firefox/downloads/latest/${id}/latest.xpi";

      # defaultArea: "navbar" (pinned to the toolbar) or "menupanel"
      # (button lives in the extensions/puzzle menu instead).
      mkExtensionEntry = {
        id,
        pinned ? false,
        defaultArea ? null,
      }: let
        base = {
          install_url = mkPluginUrl id;
          installation_mode = "force_installed";
        };
      in
        if pinned
        then base // {default_area = "navbar";}
        else
          if defaultArea != null
          then base // {default_area = defaultArea;}
          else base;

      # All extensions are wrapped here
      # Entries with their own install_url (e.g. GitHub release xpis)
      # are used as-is; everything else gets an AMO url from the id.
      mkExtensionSettings = builtins.mapAttrs (
        _: entry:
          if builtins.isAttrs entry && entry ? install_url
          then entry
          else if builtins.isAttrs entry
          then mkExtensionEntry entry
          else mkExtensionEntry {id = entry;}
      );
    in {
      SearchEngines = {
        Default = "SearXNG";
        Add = [
          {
            Name = "SearXNG";
            URLTemplate = "http://127.0.0.1:8080/search?q={searchTerms}";
            Method = "GET";
            IconURL = "http://127.0.0.1:8080/favicon.ico";
            Alias = "@s";
            Description = "Self-Hosted SearXNG";
          }
        ];
      };
      # "always", "never" or "newtab"
      DisplayBookmarksToolbar = "newtab";
      # Check about:support for extension/add-on ID strings.
      ExtensionSettings = mkExtensionSettings {
        "uBlock0@raymondhill.net" = {
          id = "ublock-origin";
          pinned = true;
        };
        "{446900e4-71c2-419f-a6a7-df9c091e268b}" = {
          id = "bitwarden-password-manager";
          pinned = true;
        };
        "{85860b32-02a8-431a-b2b1-40fbd64c9c69}" = {
          id = "github-file-icons";
          pinned = false;
        };
        "zotero@zotero.org" = {
          id = "zotero-connector";
          pinned = true;
        };
        "{762f9885-5a13-4abd-9c77-433dcd38b8fd}" = {
          id = "return-youtube-dislikes";
          pinned = false;
        };
        "{74145f27-f039-47ce-a470-a662b129930a}" = {
          id = "clearurls";
          pinned = false;
        };
        "myallychou@gmail.com" = {
          id = "youtube-recommended-videos";
          pinned = false;
        };
        "{9063c2e9-e07c-4c2c-9646-cfe7ca8d0498}" = {
          id = "old-reddit-redirect";
          pinned = false;
        };
        "github-no-more@ihatereality.space" = {
          id = "github-no-more";
          pinned = false;
        };
        "github-repository-size@pranavmangal" = {
          id = "gh-repo-size";
          pinned = false;
        };
        "@searchengineadremover" = {
          id = "searchengineadremover";
          pinned = false;
        };
        "jid1-BoFifL9Vbdl2zQ@jetpack" = {
          id = "decentraleyes";
          pinned = false;
        };
        "trackmenot@mrl.nyu.edu" = {
          id = "trackmenot";
          pinned = false;
        };
        "sponsorBlocker@ajay.app" = {
          id = "sponsorblock";
          pinned = false;
          defaultArea = "menupanel";
        };
        # Replaces clickbait thumbnails with frames from the video itself.
        "deArrow@ajay.app" = {
          id = "dearrow";
          pinned = false;
          defaultArea = "menupanel";
        };
        "{7be2ba16-0f1e-4d93-9ebc-5164397477a9}" = {
          id = "videospeed";
          pinned = false;
        };
        "{b9db16a4-6edc-47ec-a1f4-b86292ed211d}" = {
          id = "video-downloadhelper";
          pinned = true;
        };
        "webextension@metamask.io" = {
          id = "ether-metamask";
          pinned = false;
        };
        # Built from ./detour. Unsigned, so it only installs in profiles with
        # xpinstall.signatures.required = false (not the youtube profile).
        "detour@local" = {
          install_url = "file://${detour}";
          # Not force_installed, so it can be switched off in about:addons.
          installation_mode = "normal_installed";
        };
        # Not on AMO; installed from the GitHub release xpi.
        "auto-kit-login@rizecookey.net" = {
          install_url = "https://github.com/rizecookey/auto-kit-login/releases/download/v1.2.6/auto-kit-login-1.2.6-firefox.xpi";
          installation_mode = "force_installed";
          pinned = false;
        };
      };
    };

    profiles.default = {
      id = 0;
      isDefault = true;
      name = "default";

      # Re-enable Firefox captive portal detection.
      # LibreWolf disables it upstream (mozilla.cfg), which is why the
      # KA-WLAN login popup at uni never appeared. These user prefs
      # override that, so joining a hotspot opens the login page again.
      settings = {
        # Allow the unsigned Detour extension (see ExtensionSettings).
        "xpinstall.signatures.required" = false;
        # Detour reads the podcast list from Miniflux, which is a LAN address;
        # Local Network Access protection blocks that otherwise.
        "network.lna.skip-domains" = "miniflux.${domain}";

        "network.captive-portal-service.enabled" = true;
        "network.connectivity-service.enabled" = true;
        # Reset the canonical URL LibreWolf blanks out.
        "captivedetect.canonicalURL" = "http://detectportal.firefox.com/success.txt";

        # Fingerprinting protection (LibreWolf default) spoofs the JS
        # timezone to UTC, which breaks client-side time math — e.g.
        # Jellyfin's "Ends at HH:MM" during playback showed the wrong
        # hour. Keep every protection except the timezone spoof.
        "privacy.fingerprintingProtection.overrides" = "+All,-JSDateTimeUTC";

        # Never try to restore a crashed session: no
        # "Sorry. We're having trouble getting your pages back" screen.
        "browser.sessionstore.resume_from_crash" = false;
        "browser.startup.page" = 0; # 0 = blank page, never restore session

        # LibreWolf clears cookies on shutdown by default, which logs
        # everything out. Keep cookies/sessions between restarts.
        "privacy.sanitize.sanitizeOnShutdown" = false;
        "privacy.clearOnShutdown.cookies" = false;
        "privacy.clearOnShutdown.offlineApps" = false;
        "privacy.clearOnShutdown.siteSettings" = false;
        # Firefox >= 135 reads the _v2 prefs instead of the old ones;
        # their defaults clear cookies + storage on shutdown. Set them
        # too, so a prefs migration on a LibreWolf update can't re-arm
        # the wipe (this is what logged everything out after rebuilds).
        "privacy.clearOnShutdown_v2.cookiesAndStorage" = false;
        "privacy.clearOnShutdown_v2.historyFormDataAndDownloads" = false;
        "privacy.clearOnShutdown_v2.browsingHistoryAndDownloads" = false;
        "privacy.clearOnShutdown_v2.cache" = false;
        "privacy.clearOnShutdown_v2.siteSettings" = false;
      };

      bookmarks = {
        force = true; # must be explicitly set to apply bookmarks
        # Bookmarks can be opened with: CTRL + B
        # toolbar = true makes this directory the bookmarks toolbar
        settings = [
          {
            name = "Bookmarks Toolbar";
            toolbar = true;
            bookmarks = [
              {
                name = "Home";
                url = "https://idk-this-is-test.duckdns.org";
              }
              {
                name = "KIT Illias";
                url = "https://ilias.studium.kit.edu/ilias.php?baseClass=ilrepositorygui&ref_id=1";
              }
              {
                name = "KIT CAS";
                url = "https://campus.studium.kit.edu/";
              }
              {
                name = "Teams";
                url = "https://teams.microsoft.com/v2/";
              }
              {
                name = "Discord Web";
                url = "https://discord.com/app";
              }
              {
                name = "ZMM Live";
                url = "https://zmm.org/live/";
              }
              {
                name = "Google Calendar";
                url = "https://calendar.google.com/calendar";
              }
            ];
          }
        ];
      };
    };

    # YouTube profile — minimal, no login, no recommendations
    # Purpose: watch specific YouTube videos without getting sucked into the algorithm
    # The key is: NEVER log in to YouTube in this profile. No history, no recommendations.
    profiles.youtube = {
      id = 1;
      name = "youtube";
      isDefault = false;
      settings = {
        # YouTube-specific: kill recommendations
        "browser.newtabpage.enabled" = false;
        "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
        "browser.newtabpage.activity-stream.feeds.topsites" = false;
        "browser.newtabpage.activity-stream.feeds.snippets" = false;
        "browser.newtabpage.activity-stream.asrouter.userprefs.cfr" = false;
        "browser.newtabpage.activity-stream.asrouter.userprefs.snippets" = false;

        # Disable autoplay
        "media.autoplay.default" = 5; # 5 = block all
        "media.autoplay.blocking_policy" = 2;

        # Blank start page — nothing to pull you in
        "browser.startup.homepage" = "about:blank";
        "browser.startup.page" = 0; # blank page on startup

        # Same as the default profile: never restore a crashed session.
        "browser.sessionstore.resume_from_crash" = false;

        # Disable Pocket
        "extensions.pocket.enabled" = false;

        # Same: don't wipe cookies on shutdown (not used for logins,
        # but avoids the same surprise if that changes).
        "privacy.sanitize.sanitizeOnShutdown" = false;
        "privacy.clearOnShutdown.cookies" = false;
        "privacy.clearOnShutdown.offlineApps" = false;
        "privacy.clearOnShutdown.siteSettings" = false;
        # Same _v2 prefs as the default profile (see comment there).
        "privacy.clearOnShutdown_v2.cookiesAndStorage" = false;
        "privacy.clearOnShutdown_v2.historyFormDataAndDownloads" = false;
        "privacy.clearOnShutdown_v2.browsingHistoryAndDownloads" = false;
        "privacy.clearOnShutdown_v2.cache" = false;
        "privacy.clearOnShutdown_v2.siteSettings" = false;
      };

      bookmarks = {
        force = false;
        settings = [];
      };
    };
  };

  # Desktop entry for the YouTube profile
  home.packages = [
    (pkgs.makeDesktopItem {
      name = "librewolf-youtube";
      desktopName = "LibreWolf (YouTube)";
      comment = "LibreWolf — YouTube profile (no login, no recommendations)";
      exec = "librewolf -P youtube %u";
      icon = "librewolf";
      categories = ["Network" "WebBrowser"];
      mimeTypes = ["text/html" "x-scheme-handler/http" "x-scheme-handler/https"];
      startupWMClass = "librewolf";
    })
  ];
}
