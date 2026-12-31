# Daily routine, driven by the "Daily Routine" Google Calendar. Its events, e.g.
# "Run: Put your running clothes on", show a full-screen cue when they start.
# Phone and watch use the same event's normal Google Calendar notification.
# "Meditate" and "Zazen" open Liturgy instead (./home/programs/liturgy). In the
# morning it doesn't wait for the event: Liturgy is the first thing to open when
# the laptop is started or woken for the first time that day.
# The agenda panel also opens by itself at login.
{
  lib,
  pkgs,
  ...
}: let
  # Runs inside the full-screen terminal. Ignores input for the first few
  # seconds, so typing in another window can't dismiss it by accident.
  screen = pkgs.writeShellApplication {
    name = "routine-screen";
    runtimeInputs = [pkgs.figlet pkgs.coreutils pkgs.ncurses];
    text = ''
      sleep 0.5 # let the window reach its full-screen size
      cols=$(tput cols)
      clear
      printf '\n\n\n\n'
      figlet -c -w "$cols" -- "$1"
      printf '\n%*s\n\n\n' "$(((cols + ''${#2}) / 2))" "$2"
      sleep 5
      while read -r -s -t 0.1 -n 1000 _; do :; done
      hint="Press Enter to close"
      printf '%*s\n' "$(((cols + ''${#hint}) / 2))" "$hint"
      read -r -s _
    '';
  };

  cue = pkgs.writeShellApplication {
    name = "routine-cue";
    runtimeInputs = [pkgs.kitty pkgs.util-linux];
    text = ''
      case "$1" in
        Meditate) if command -v liturgy >/dev/null; then exec liturgy --cue morning; fi ;;
        Zazen) if command -v liturgy >/dev/null; then exec liturgy --cue evening; fi ;;
      esac

      # Don't interrupt a sit: wait until Liturgy is closed, and show the cue
      # then if its event (end time in ms, third argument) is still running.
      if [ -n "''${XDG_RUNTIME_DIR:-}" ]; then
        exec 9>"$XDG_RUNTIME_DIR/liturgy.lock"
        flock 9
        exec 9>&-
      fi
      if [ -n "''${3:-}" ] && [ "$(date +%s)" -ge "$(($3 / 1000))" ]; then exit 0; fi

      exec kitty --class routine-cue --start-as=fullscreen -o font_size=24 \
        ${lib.getExe screen} "$1" "''${2:-}"
    '';
  };

  # A plugin source is a directory of plugins, each in its own subdirectory.
  plugin = pkgs.runCommandLocal "noctalia-plugin-routine" {} ''
    mkdir -p $out
    cp -r ${./plugin} $out/routine
  '';
in {
  home.packages = [cue]; # `routine-cue "Run" "text"` also works by hand

  programs.noctalia = {
    extraPackages = [cue];
    settings.plugins = {
      enabled = ["monkeman/routine"];
      source = [
        {
          name = "nix-routine";
          kind = "path";
          location = plugin;
          enabled = true;
        }
      ];
    };
  };

  # Runs after the other autostart entries, which switch workspaces, and after
  # Liturgy is closed if it is the first login of the day.
  programs.niri.settings.spawn-at-startup = [
    {
      command = [
        "bash"
        "-c"
        "sleep 20 && flock \"$XDG_RUNTIME_DIR/liturgy.lock\" noctalia msg panel-open monkeman/day-agenda:agenda"
      ];
    }
  ];
}
