# Configuration for my Laptop: `Lenovo Yoga 9 Series`
{
  config,
  pkgs,
  inputs,
  ...
}: {
  imports = [
    # System Related Stuff
    ../../nixos/home-manager.nix
    ../../nixos/fonts.nix
    ../../nixos/users.nix
    ../../nixos/utils.nix
    ../../nixos/audio.nix
    ../../nixos/boot.nix
    ../../nixos/nix.nix
    ../../nixos/bluetooth.nix
    # ../../nixos/hyprland.nix  # Switched to Niri
    ../../nixos/greetd.nix
    # ../../nixos/sddm.nix
    ../../nixos/automount-nas.nix
    ../../nixos/kdeconnect.nix
    ../../nixos/blockedsites.nix
    ../../nixos/media-monitor.nix
    ../../nixos/papers-bindmount.nix
    ../../nixos/netbird.nix
    ../../nixos/flatpak.nix
    ../../nixos/pi.nix
    ../../nixos/sops.nix
    # ../../nixos/nvix.nix
    # ../../nixos/ventoy.nix # For USB flashing, to start `ventoy-gui` the `.desktop` doesnt work for me.
    ../../nixos/laptop.nix
    ../../nixos/luks.nix
    ../../nixos/games.nix

    # Service
    ../../nixos/syncthing.nix
    ../../nixos/searxng.nix
    # ../../nixos/hindsight.nix

    # Don't change this.
    ./hardware-configuration.nix
    ./disko.nix
    ./variables.nix
  ];

  # Patch spotify-player: authenticate subcommand never saves credentials.json
  # Noctalia v5 is a native shell (no quickshell fork), so the Qt 6.12
  # overlay patches from the v4 setup are gone. The flake's home module
  # defaults programs.noctalia.package to the flake's own (cachix-pinned)
  # build, no overlay needed.
  nixpkgs.overlays = [
    # niri: hide the wl-mirror window from Alt+Tab and do not dim the other
    # monitor, so a mirrored screen shows the switcher properly. Compiled from
    # source because of the patch.
    (final: prev: {
      niri = prev.niri.overrideAttrs (old: {
        patches = (old.patches or []) ++ [../../home/system/niri/patches/recent-windows-mirror.patch];
      });
    })
    (final: prev: {
      spotify-player = prev.spotify-player.overrideAttrs (oldAttrs: {
        patches =
          (oldAttrs.patches or [])
          ++ [
            ./../../patches/spotify-player-save-credentials.patch
          ];
      });
    })
    # TEMP: googlefonts re-tagged the nanoemoji v0.16.0 tarball, breaking the
    # pinned hash (cascades: nanoemoji -> openmoji -> fontconfig -> steam).
    # Remove this overlay after `nix flake update` lands a nixpkgs with the
    # corrected hash.
    (final: prev: {
      python3Packages = prev.python3Packages.overrideScope (pf: pp: {
        nanoemoji = pp.nanoemoji.overrideAttrs (old: {
          src = old.src.overrideAttrs (_: {
            outputHash = "sha256-FysyKC01XBnRiur5RR9fcsTxQqE8x0JJHSoe3q6JtKc=";
          });
        });
      });
    })
  ];

  # Stylix kmscon module uses removed options in current nixpkgs
  stylix.targets.kmscon.enable = false;
  # stylix.targets.gnome.enable = false;

  # Fixed UID for restoring staged home files before user creation.
  # Key: SSH from the desktop (logos), see services.openssh below.
  users.users.${config.var.username} = {
    uid = 1000;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAB8cJ9b1wXvACyXnkPQjl0A0N5W8Ad9KytWgDI5vIic monkeman@logos"
    ];
  };
  home-manager.users."${config.var.username}" = import ./home.nix;

  # SSH from the desktop (logos) so a Claude session there can work on this
  # laptop too. Key-only: the laptop roams onto untrusted networks.
  services.openssh = {
    enable = true;
    ports = [22];
    openFirewall = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };

  # Enables emulation of arm system to compile NixOS for Raspberry device.
  boot.binfmt.emulatedSystems = ["aarch64-linux"];

  # Do Not Change!
  system.stateVersion = "25.05";
}
