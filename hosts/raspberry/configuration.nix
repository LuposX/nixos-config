# Configuration for RPi 3B
# Source: https://git.eisfunke.com/config/nixos/-/blob/main/devices/emerald.nix, https://www.eisfunke.com/posts/2023/nixos-on-raspberry-pi.html
{config, ...}: {
  imports = [
    # System Related Stuff
    ../../nixos/home-manager.nix
    ../../nixos/users.nix
    ../../nixos/nix.nix

    # Modules
    ../../server-modules/ssh.nix
    ../../server-modules/adguard.nix
    ../../server-modules/raspberry.nix
    ../../server-modules/glance.nix
    ../../server-modules/miniflux.nix
    ../../server-modules/nginx.nix
    ../../server-modules/netbird.nix
    ../../server-modules/wakeserver.nix

    ./hardware-configuration.nix
    ./variables.nix

    ./secrets # CHANGEME: You should probably remove this line, this is where I store my secrets
  ];

  # Key: SSH from the laptop (pneuma). Public key, so plaintext, not sops.
  users.users.${config.var.username}.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFcJfpmkA9Wkvcav5UvNiVw6J5fSN31xhaJTZv0kz6Nw monkeman@prohairesis"
  ];

  home-manager.users."${config.var.username}" = import ./home.nix;

  documentation.man.cache.enable = false;

  # Do Not Change!
  system.stateVersion = "25.11";
}
