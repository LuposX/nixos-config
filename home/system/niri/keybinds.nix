{
  config,
  pkgs,
  ...
}:

let
  apps = import ./applications.nix { inherit pkgs; };

  # Noctalia v5 IPC: `noctalia msg <command>` (v4 was `noctalia-shell ipc call <object> <method>`).
  noctalia =
    cmd:
    [
      "noctalia"
      "msg"
    ]
    ++ (pkgs.lib.splitString " " cmd);

  # Noctalia's switcher instead of niri's built-in one: niri's dims every other
  # output (so also a mirrored one) and cannot leave out the wl-mirror window.
  # While mirroring, only list windows of the focused output, which hides it.
  windowSwitcher = pkgs.writeShellScript "window-switcher" ''
    scope=all
    ${pkgs.procps}/bin/pgrep -x wl-mirror >/dev/null && scope=output
    exec noctalia msg window-switcher hold "$scope" "$@"
  '';
in
{
  programs.niri.settings.binds = with config.lib.niri.actions; {
    # Hardware Keys - Volume
    "XF86AudioRaiseVolume".action.spawn = noctalia "volume-up"; # output increase
    "XF86AudioLowerVolume".action.spawn = noctalia "volume-down"; # output decrease
    "XF86AudioMute".action.spawn = noctalia "volume-mute"; # output mute
    "shift+XF86AudioRaiseVolume".action.spawn = noctalia "mic-volume-up"; # input increase
    "shift+XF86AudioLowerVolume".action.spawn = noctalia "mic-volume-down"; # input decrease
    "shift+XF86AudioMute".action.spawn = noctalia "mic-mute"; # input mute
    # v4 had a dedicated volume panel; v5 volume lives in the control center.
    "control+XF86AudioMute".action.spawn = noctalia "panel-toggle control-center";

    # Hardware Keys - Media
    "XF86AudioPlay".action.spawn = noctalia "media toggle";
    "XF86AudioNext".action.spawn = noctalia "media next";
    "XF86AudioPrev".action.spawn = noctalia "media previous";

    # Hardware Keys - Brightness
    "XF86MonBrightnessUp".action.spawn = ["brightnessctl" "set" "+10%"];
    "XF86MonBrightnessDown".action.spawn = ["brightnessctl" "set" "10%-"];

    # Applications
    "super+space".action.spawn = noctalia "panel-toggle launcher";
    "super+shift+space".action = switch-layout "next";  # Keyboard layout (DE <-> US)
    "super+return".action = spawn apps.terminal;
    "super+b".action = spawn apps.browser;
    "super+shift+b".action = spawn [ "librewolf" "-P" "youtube" ];  # YouTube profile (no login, no recommendations)
    "super+e".action = spawn apps.fileManager;
    "super+c".action.spawn = noctalia "panel-toggle clipboard";
    "super+a".action.spawn = noctalia "panel-toggle monkeman/day-agenda:agenda"; # Today's agenda timeline (side panel)
    "alt+shift+c".action = spawn ["caffeine"];  # Caffeine toggle (idle inhibit)

    # Grep and Open Files (uses fzf)
    "super+g".action = spawn ["bash" "-c" "find /home -type f 2>/dev/null | fzf | xargs -r xdg-open"];


    # Window Management
    "super+q".action = close-window;
    "super+f".action = fullscreen-window;
    "super+t".action = toggle-window-floating;
    "super+o".action = toggle-overview;
    "alt+tab".action.spawn = ["${windowSwitcher}"];
    "alt+shift+tab".action.spawn = ["${windowSwitcher}" "reverse"];
    "super+tab".action.spawn = ["${windowSwitcher}"];
    "super+shift+tab".action.spawn = ["${windowSwitcher}" "reverse"];
    "mod+minus".action = set-column-width "-5%";
    "mod+plus".action = set-column-width "+5%";
    "mod+shift+minus".action = set-window-height "-5%";
    "mod+shift+plus".action = set-window-height "+5%";

    # Screenshots
    "super+p".action.screenshot = [ ];  # Screenshot
    "super+shift+p".action.screenshot-screen = [ ];  # Screenshot current screen
    "control+shift+p".action.screenshot = [ ];  # Screenshot region
    "alt+control+p".action.spawn = ["${pkgs.bash}/bin/bash" "-c" "${pkgs.grim}/bin/grim -g \"\\$(${pkgs.slurp}/bin/slurp)\" - | ${pkgs.wl-clipboard}/bin/wl-copy && ${pkgs.swappy}/bin/swappy -f -"];  # Screenshot region + edit (Swappy)

    # Focus Navigation
    "super+left".action = focus-column-left;
    "super+right".action = focus-column-right;
    "super+up".action = focus-workspace-up;
    "super+down".action = focus-workspace-down;

    # Window Movement (Master/Tile layout)
    "super+shift+left".action = move-column-left;
    "super+shift+right".action = move-column-right;
    "super+shift+up".action = move-column-to-workspace-up;
    "super+shift+down".action = move-column-to-workspace-down;

    # Workspace Management (1-4)
    "super+1".action.focus-workspace = 1;
    "super+2".action.focus-workspace = 2;
    "super+3".action.focus-workspace = 3;
    "super+4".action.focus-workspace = 4;
    "super+5".action.focus-workspace = 5;
    "super+6".action.focus-workspace = 6;
    "super+7".action.focus-workspace = 7;

    # Move window to workspace
    "super+shift+1".action.move-window-to-workspace = 1;
    "super+shift+2".action.move-window-to-workspace = 2;
    "super+shift+3".action.move-window-to-workspace = 3;
    "super+shift+4".action.move-window-to-workspace = 4;
    "super+shift+5".action.move-window-to-workspace = 5;
    "super+shift+6".action.move-window-to-workspace = 6;
    "super+shift+7".action.move-window-to-workspace = 7;

    # Lock Screen
    "super+l".action.spawn = noctalia "session lock";

    # Clipboard picker
    "shift+super+c".action = spawn [
      "${pkgs.wofi}/bin/wofi"
      "--show=clipboard"
      "-p" "Clipboard: "
    ];

    # Emoji picker
    "shift+super+e".action = spawn [
      "${pkgs.wofi-emoji}/bin/wofi-emoji"
      "-p" "Emoji: "
    ];
  };
}
