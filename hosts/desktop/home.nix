{
  pkgs,
  pkgsStable,
  config,
  inputs,
  ...
}: {
  imports = [
    # User-specific Configurations
    ./variables.nix

    # Programs
    ../../home/programs/kitty
    ../../home/programs/shell
    # ../../home/programs/firefox
    ../../home/programs/git
    ../../home/programs/gh
    ../../home/programs/lazygit
    ../../home/programs/thunar
    ../../home/programs/vscode
    ../../home/programs/sioyek
    # ../../home/programs/readest
    ../../home/programs/ssh
    ../../home/programs/spotify
    ../../home/programs/thunderbird
    # ../../home/programs/tailscale
    # ../../home/programs/anyrun
    ../../home/programs/nvf
    ../../home/programs/java
    ../../home/programs/nnn
    ../../home/programs/librewolf
    ../../home/programs/misc
    ../../home/programs/claude-code
    # ../../home/programs/nvix

    ## ../../home/programs/aversion

    # Scripts
    ../../home/scripts # All scripts

    # System
    ../../home/system/wofi
    # ../../home/system/hyprpanel  # Switched to Niri with Noctalia
    # ../../home/system/hyprland  # Switched to Niri
    # ../../home/system/hyprpaper  # Switched to Niri
    ../../home/system/niri
    ../../home/system/mime
    # ../../home/system/hyprlock  # Switched to Niri
    # ../../home/system/hypridle  # Switched to Niri
    ../../home/system/udiskie
    ../../home/system/gvfs-cleanup
    # ../../home/system/clipman # Switched to Niri with wl-paste

    ./secrets # CHANGEME: You should probably remove this line, this is where I store my secrets
  ];

  home = {
    inherit (config.var) username;
    homeDirectory = "/home/" + config.var.username;

    packages =
      (with pkgs; [
        # Apps
        gnome-calendar # Calendar
        wl-mirror # For Screen Mirroring in Noctalia
        resources # Monitor for your system resources
        gnome-clocks
        popsicle
        tor
        tor-browser
        ledger-udev-rules
        ledger-live-desktop
        kdePackages.kleopatra
        telegram-desktop
        wireguard-ui
        yt-dlp
        chafa
        pferd
        signal-desktop

        prismlauncher
        sdl3.lib

        # Dev
        uv
        reptyr
        bun

        # Utils
        zip
        unzip
        pfetch
        fastfetch
        wakeonlan
        universal-android-debloater

        # Image viewer (for xdg-open)
        imv

        # Key Stuff
        gnupg
        pinentry-curses

        # Fun
        peaclock
        cbonsai
        pipes
        cmatrix

        # Spyware, use web-client.
        # zoom-us
      ])
      # STABLE (big / heavy / slow-moving)
      ++ (with pkgsStable; [
        zotero
        qbittorrent
        libreoffice-qt6 # Office Stuff
        texlive.combined.scheme-full # TeX Live — huge, only update with stable
        android-tools
      ]);

    # Don't touch this
    stateVersion = "25.05";
  };

  programs.home-manager.enable = true;
  # services.aversion.enable = true;

  # SSH config as plaintext: contains no secrets. This host only holds
  # public keys (authorized_keys), so no outbound ssh to the servers.
  programs.ssh.settings = {
    "github-personal.com" = {
      hostname = "github.com";
      user = "git";
      identityFile = "~/.ssh/github_personal/id_ed25519";
      identitiesOnly = true;
    };
    "github-website.com" = {
      hostname = "github.com";
      user = "git";
      identityFile = "~/.ssh/github_website/id_ed25519";
      identitiesOnly = true;
    };
    "gitlab.com" = {
      hostname = "gitlab.com";
      user = "git";
      identityFile = "~/.ssh/gitlab_uni/id_ed25519";
      identitiesOnly = true;
    };
    # Must list both names: Host matches the string you type, not hostname.
    "bwunicluster bwunicluster.scc.kit.edu" = {
      hostname = "bwunicluster.scc.kit.edu";
      user = "ka_uynqx";
      identityFile = "~/.ssh/bwunicluster_id_ed25519";
      identitiesOnly = true;
    };
    # Laptop over NetBird (works on any network); key authorized in
    # hosts/laptop/configuration.nix.
    "pneuma laptop" = {
      hostname = "pneuma.netbird.cloud";
      user = "monkeman";
      identityFile = "~/.ssh/id_laptop";
      identitiesOnly = true;
    };
    # KIT ATIS student pool (needs the KIT VPN). The gateway accepts the
    # key; the pool PCs only accept the password (home mounted at login).
    "kit-gw i08fs1 i08fs1.informatik.kit.edu" = {
      hostname = "i08fs1.informatik.kit.edu";
      user = "s_schupp";
      identityFile = "~/.ssh/kit_pool";
      identitiesOnly = true;
      addressFamily = "inet";
    };
    "i08pc*" = {
      hostname = "%h.informatik.kit.edu";
      user = "s_schupp";
      proxyJump = "kit-gw";
      identityFile = "~/.ssh/kit_pool";
      identitiesOnly = true;
      addressFamily = "inet";
    };
  };
}
