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
    ../../home/programs/ghosty
    ../../home/programs/kitty
    ../../home/programs/shell
    # ../../home/programs/firefox
    ../../home/programs/git
    ../../home/programs/gh
    ../../home/programs/lazygit
    ../../home/programs/thunar
    ../../home/programs/vscode
    ../../home/programs/lean
    ../../home/programs/sioyek
    # ../../home/programs/readest
    ../../home/programs/ssh
    ../../home/programs/spotify
    ../../home/programs/thunderbird
    #  ../../home/programs/tailscale
    # ../../home/programs/anyrun
    ../../home/programs/nvf
    ../../home/programs/java
    ../../home/programs/nnn
    ../../home/programs/librewolf
    ../../home/programs/aversion
    ../../home/programs/misc
    # ../../home/programs/nvix

    # Scripts
    ../../home/scripts # All scripts

    # System
    # ../../home/system/wofi
    ../../home/system/niri
    #../../home/system/hyprpanel
    #../../home/system/hyprland
    #../../home/system/hyprpaper
    ../../home/system/mime
    #../../home/system/hyprlock
    # ../../home/system/swayidle
    ../../home/system/udiskie
    ../../home/system/gvfs-cleanup
    # ../../home/system/clipman # Switched to Niri with wl-paste

    ./secrets # CHANGEME: You should probably remove this line, this is where I store my secrets
  ];

  home = {
    inherit (config.var) username;
    homeDirectory = "/home/" + config.var.username;

    packages =
      # UNSTABLE (system / fast-moving / dev / wayland)
      (with pkgs; [
        # Apps
        wireguard-tools
        teams-for-linux
        (fluffychat.overrideAttrs (old: {
          # Workaround for broken LD_LIBRARY_PATH quoting in the wrapper:
          # stray " chars make libsqlcipher.so unresolvable ("An error occured
          # while init the app" toast on startup).
          postFixup =
            (old.postFixup or "")
            + ''
              sed -i '/LD_LIBRARY_PATH/s/"//g' $out/bin/fluffychat
            '';
        })) # matrix
        signal-desktop

        # Dev
        uv
        ripgrep

        # Utils
        zip
        unrar
        unzip
        pfetch
        fastfetch
        cliphist # For clipboard history in Noctalia
        wl-mirror # For Screen Mirroring in Noctalia
        wakeonlan
        yt-dlp
        chafa
        pferd

        # Image viewer (for xdg-open)
        cosmic-viewer

        # Key Stuff
        gnupg
        pinentry-curses

        # Fun
        peaclock
        cbonsai
        pipes
        cmatrix

        # Games
        adwaita-icon-theme
        universal-android-debloater
      ])
      # STABLE (big / heavy / slow-moving GUI apps)
      ++ (with pkgsStable; [
        resources
        gnome-calendar
        gnome-text-editor
        gnome-clocks
        newsflash

        zotero
        telegram-desktop
        libreoffice

        qbittorrent
        texlive.combined.scheme-full # TeX Live — huge, only update with stable

        android-tools

        ungoogled-chromium
      ]);

    # Don't touch this
    stateVersion = "25.05";
  };

  programs.home-manager.enable = true;

  services.aversion.enable = true;

  # SSH config as plaintext: contains no secrets (hostnames, users, key
  # paths only). This host initiates connections to both servers.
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
    logos = {
      hostname = "logos.netbird.cloud";
      user = config.var.username;
      identityFile = "~/.ssh/logos_id_ed25519";
      identitiesOnly = true;
    };
    prohairesis = {
      hostname = "prohairesis.netbird.cloud";
      user = config.var.username;
      identityFile = "~/.ssh/prohairesis_id_ed25519";
      identitiesOnly = true;
    };
    # Must list both names: Host matches the string you type, not hostname.
    "bwunicluster bwunicluster.scc.kit.edu" = {
      hostname = "bwunicluster.scc.kit.edu";
      user = "ka_uynqx";
      identityFile = "~/.ssh/bwunicluster_id_ed25519";
      identitiesOnly = true;
    };
  };
}
