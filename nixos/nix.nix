{
  config,
  inputs,
  pkgs,
  ...
}: let
  autoGarbageCollector = config.var.autoGarbageCollector;

  pkgsStable = import inputs.nixpkgs-stable {
    # import-arg `system` is fine; the DEPRECATED thing is reading `pkgs.system`
    # (alias warns since nixpkgs 2025-10-28) — use pkgs.stdenv.hostPlatform.system
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
    config.allowBroken = false;

    config.permittedInsecurePackages = [
      "electron-36.9.5"
    ];
  };
in {
  # Make pkgsStable available everywhere
  _module.args.pkgsStable = pkgsStable;

  # Grants passwordless sudo permission for nixos-rebuild
  security.sudo.extraRules = [
    {
      users = [config.var.username];
      commands = [
        {
          command = "/run/current-system/sw/bin/nixos-rebuild";
          options = ["NOPASSWD"];
        }
      ];
    }
  ];

  nixpkgs.config = {
    allowUnfree = true;
    allowBroken = false;

    # olm (encryption lib for nheko) is EOL upstream but still needed
    permittedInsecurePackages = ["olm-3.2.16"];

    # gtk2 is flagged broken (removal planned for 27.05) but still builds.
    # lutris still ships it in its runtimeLibs, so downgrading to a warning
    # until lutris migrates to gtk3.
    problems.handlers."gtk+".broken = "warn";
  };

  nix = {
    nixPath = ["nixpkgs=${inputs.nixpkgs}"];

    channel.enable = false;

    settings = {
      auto-optimise-store = true;
      experimental-features = ["nix-command" "flakes"];

      substituters = [
        "https://cache.nixos.org"
        "https://hyprland.cachix.org"
        "https://nix-community.cachix.org"
        "https://numtide.cachix.org"
        "https://niri.cachix.org"
        "https://vicinae.cachix.org"
        "https://nix-community.cachix.org"
        "https://claude-code.cachix.org"
        "https://noctalia.cachix.org"
      ];

      trusted-public-keys = [
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "numtide.cachix.org-1:2ps1kLBUWjxIneOy1Ik6cQjb41X0iXVXeHigGmycPPE="
        "niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964="
        "vicinae.cachix.org-1:1kDrfienkGHPYbkpNj1mWTr7Fm1+zcenzgTizIcI3oc="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "claude-code.cachix.org-1:YeXf2aNu7UTX8Vwrze0za1WEDS+4DuI2kVeWEE4fsRk="
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      ];
    };

    gc = {
      automatic = autoGarbageCollector;
      persistent = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
  };
}
