# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{
  config,
  pkgs,
  inputs,
  ...
}: {
  imports = [
    # System Related Stuff
    ../../nixos/pi.nix
    ../../nixos/home-manager.nix
    ../../nixos/fonts.nix
    ../../nixos/users.nix
    ../../nixos/utils.nix
    ../../nixos/audio.nix
    ../../nixos/boot.nix
    ../../nixos/nix.nix
    ../../nixos/bluetooth.nix
    # ../../nixos/hyprland.nix  # Switched to Niri
    ##../../nixos/sddm.nix # Switched to greetd with Noctalia
    ../../nixos/greetd.nix
    ../../nixos/automount-nas.nix
    ../../nixos/kdeconnect.nix
    ../../nixos/blockedsites.nix
    ../../nixos/netbird.nix
    ../../nixos/media-monitor.nix
    ../../nixos/wol.nix
    ../../nixos/songbeamer.nix
    ../../nixos/flatpak.nix
    # ../../nixos/auto-shutdown.nix
    ../../nixos/sops.nix
    # ../../nixos/nvix.nix
    # ../../nixos/ventoy.nix # For USB flashing, to start `ventoy-gui` the `.desktop` doesnt work for me.

    # Service
    ../../nixos/syncthing.nix
    ../../nixos/searxng.nix
    # ../../nixos/hindsight.nix

    # Don't change this.
    ./hardware-configuration.nix
    ./variables.nix
  ];

  # Enables emulation of arm system to compile NixOS for Raspberry device.
  boot.binfmt.emulatedSystems = ["aarch64-linux"];

  # i2c-dev for ddcutil (DDC/CI brightness on external monitors, used by
  # Noctalia and the niri brightness script).
  hardware.i2c.enable = true;

  # FHS environment for running prebuilt binaries/anticheat launchers
  # outside of Steam itself (nixpkgs.config.allowUnfree is set in nix.nix,
  # which covers the steam-unwrapped dependency of steam-run).
  environment.systemPackages = [pkgs.steam-run];

  # Build packages with ROCm/HIP support (e.g. Blender HIP, ffmpeg)
  nixpkgs.config.rocmSupport = true;

  networking.firewall.allowedTCPPorts = [8888]; # For jupyter
  services.fail2ban = {
    enable = true;
    maxretry = 5;
    ignoreIP = ["192.168.12.25"]; # the laptop
  };
  services.media-consumption-monitor.enable = false;
  services.openssh = {
    enable = true;
    ports = [22];
    openFirewall = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = true;
    };
  };

  # Kills processes when too much ram is used
  systemd.oomd.enable = true;
  systemd.oomd.enableUserSlices = true;
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 30;
  };

  virtualisation.docker.enable = true;

  # Patch spotify-player: authenticate subcommand never saves credentials.json
  # Noctalia v5 is a native shell (no quickshell fork), so the Qt 6.12
  # overlay patches from the v4 setup are gone. The flake's home module
  # defaults programs.noctalia.package to the flake's own (cachix-pinned)
  # build, no overlay needed.
  nixpkgs.overlays = [
    (final: prev: {
      spotify-player = prev.spotify-player.overrideAttrs (oldAttrs: {
        patches =
          (oldAttrs.patches or [])
          ++ [
            ./../../patches/spotify-player-save-credentials.patch
          ];
      });
    })
  ];

  # Stylix kmscon module uses removed options in current nixpkgs
  stylix.targets.kmscon.enable = false;

  # Key: SSH from the laptop (pneuma). Declared here rather than only via
  # the home-manager sops secret, whose file lives in /run/user and is
  # missing until the user logs in (e.g. after a reboot or wake-on-LAN).
  users.users.${config.var.username}.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEQQUT8b1S7D9+xYW2lYYGTazJyjukaXr7cxsXQrCW/H monkeman@logos"
  ];

  home-manager.users."${config.var.username}" = import ./home.nix;

  # Do Not Change!
  system.stateVersion = "25.05";
}
