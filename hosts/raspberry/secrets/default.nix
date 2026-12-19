# Those are my secrets, encrypted with sops
# You shouldn't import this file, unless you edit it
{
  pkgs,
  config,
  ...
}: let
  username = config.var.username;
in {
  sops = {
    age.keyFile = "/home/${username}/.config/sops/age/keys.txt";
    defaultSopsFile = ./secrets.yaml;

    secrets = {
      adguard-pwd = {
        group = "glance";
        mode = "0440"; # owner+group can read
      };
      duckdns-dns-token = {path = "/etc/duckdns/dnskey.txt";};

      # Keys
      # sshd reads authorized_keys as the target user, so it must be
      # user-readable. Default sops-nix ownership (root, 0440+) makes sshd
      # silently ignore the file -> "Permission denied (publickey)".
      # neededForUsers deploys it in the early activation stage, before
      # sshd starts, so a fresh boot can't race and lock out SSH.
      ssh-prohairesis-pub = {
        neededForUsers = true;
        path = "/home/${username}/.ssh/authorized_keys";
        owner = username;
        group = "users";
        mode = "0400";
      };

      netbird-setup-key = {
        owner = "root";
        group = "root";
        mode = "0440";
      };
      # Miniflux initial admin user, as a systemd EnvironmentFile
      # (ADMIN_USERNAME / ADMIN_PASSWORD). Read by root before the service
      # drops to its DynamicUser, hence owner-only.
      miniflux-admin-credentials = {
        owner = "root";
        group = "root";
        mode = "0400";
      };
    };
  };

  environment.systemPackages = with pkgs; [sops age];
}
