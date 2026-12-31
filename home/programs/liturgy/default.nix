# Daily liturgy: a local page that runs the morning and evening practice
# (bells, sitting timer, chants, streak). Start "Liturgy" from the launcher.
# The matching printed book is in ~/Projects/Typst-Projects/prayer-book.
#
# Sits are saved in ~/.local/share/liturgy-browser, not in this repo.
{
  config,
  lib,
  pkgs,
  pkgsStable,
  ...
}: let
  # Recordings by Ocean Mind Sangha (https://oceanmindsangha.org/liturgy).
  # Downloaded at build time: they are not ours to publish in this repo.
  recording = path: hash:
    pkgs.fetchurl {
      url = "https://static1.squarespace.com/static/655930915f8fa21d47898b4d/t/${path}";
      name = "chant-recording";
      inherit hash;
    };

  # `length` cuts the silence at the end (seconds).
  chants = {
    vestment = {
      src = recording "65e894a054861d334ed2f19b/1709741219549/Verse+of+the+Kesa.m4a" "sha256-fCDK7PHkFGXB+WiDbPfdd8G3X0GdvpEMDS0WkSIu0G0=";
      length = "122.2";
    };
    heart-sutra = {
      src = recording "66141e1fbf7cd237bc046d2d/1712594473526/Prajna+Paramita+Heart+Sutra.mp3" "sha256-qS+18TSxMEbWeOY8c6zCy+CFnALSma0kcSaobeT7Dys=";
      length = "209";
    };
    immeasurables = {
      src = recording "65e894d74b67405dff5696dc/1709741275116/Four+Immeasurables_long.m4a" "sha256-LHdQNB7LpfgACy95Eyxe2drCKClNmKSkV3UJinGVr6I=";
      length = "143";
    };
    vows = {
      src = recording "65e8946c1cc61d5bf157eb10/1709741168380/Four+Bodhisattva+Vows.m4a" "sha256-uq6GdP2HZNcQVU2jbOanG+XcJ2MEtJvR2FaeWbtS49M=";
      length = "192.6";
    };
  };

  # The page follows the system theme (stylix).
  theme = let
    c = config.lib.stylix.colors;
  in
    pkgs.writeText "theme.css" ''
      :root {
        --bg: #${c.base00};
        --line: #${c.base02};
        --dim: #${c.base03};
        --fg: #${c.base05};
        --accent: #${c.base09};
        --font: "${config.stylix.fonts.monospace.name}";
      }
    '';

  site = pkgs.runCommandLocal "liturgy" {nativeBuildInputs = [pkgs.ffmpeg-headless];} ''
    mkdir -p $out/audio
    cp ${./index.html} $out/index.html
    cp ${theme} $out/theme.css
    cp ${./bell.mp3} $out/audio/bell.mp3
    ${lib.concatStrings (lib.mapAttrsToList (name: c: ''
        # Same loudness for every chant.
        ffmpeg -v error -i ${c.src} -vn -t ${c.length} -af loudnorm=I=-20:TP=-2 \
          -ar 44100 -c:a libmp3lame -q:a 4 $out/audio/${name}.mp3
      '')
      chants)}
  '';

  # While the window is open: laptop stays awake (./home/scripts/caffeine) and
  # notifications are silenced. Both go back to what they were when it closes.
  # `liturgy --cue morning` (or evening) is what the daily routine runs (./home/programs/routine).
  liturgy = pkgs.writeShellApplication {
    name = "liturgy";
    runtimeInputs = [pkgsStable.ungoogled-chromium pkgs.util-linux pkgs.jq];
    text = ''
      # Login shells may lack this, and noctalia msg needs it.
      if [ -z "''${WAYLAND_DISPLAY:-}" ]; then
        WAYLAND_DISPLAY="$(systemctl --user show-environment | sed -n 's/^WAYLAND_DISPLAY=//p')"
        export WAYLAND_DISPLAY
      fi

      # Only one at a time; the routine also waits for this lock before showing a cue.
      exec 9>"$XDG_RUNTIME_DIR/liturgy.lock"
      if ! flock -n 9; then
        id="$(niri msg --json windows | jq -r 'first(.[] | select(.title == "Liturgy") | .id) // empty')"
        [ -z "$id" ] || niri msg action focus-window --id "$id"
        exit 0
      fi

      awake=0 silenced=0
      restore() {
        if [ "$awake" = 1 ] && [ "$(caffeine-status)" = 1 ]; then caffeine || true; fi
        if [ "$silenced" = 1 ]; then noctalia msg notification-dnd-set off || true; fi
      }
      trap restore EXIT
      if [ "$(caffeine-status)" = 0 ] && caffeine; then awake=1; fi
      if [ "$(noctalia msg notification-dnd-status)" = off ] && noctalia msg notification-dnd-set on; then silenced=1; fi

      # Your own chants: tell the page which files are there.
      own="$HOME/Music/liturgy"
      if [ ! -d "$own" ]; then
        mkdir -p "$own"
        cp --no-preserve=mode ${./own-chants.txt} "$own/README.txt"
      fi
      texts='{}' audio='{}'
      shopt -s nullglob nocaseglob
      for f in "$own"/*.txt; do
        name="$(basename "''${f%.*}")"
        [ "$name" = README ] || texts="$(jq -c --arg n "$name" --rawfile t "$f" '.[$n] = $t' <<<"$texts")"
      done
      for f in "$own"/*.{mp3,m4a,ogg,opus,flac,wav}; do
        audio="$(jq -c --arg n "$(basename "''${f%.*}")" --arg f "$(basename "$f")" '.[$n] = $f' <<<"$audio")"
      done
      custom="$XDG_RUNTIME_DIR/liturgy-custom.js"
      printf 'CUSTOM=%s;\n' "$(jq -nc --arg dir "$own" --argjson texts "$texts" --argjson audio "$audio" '$ARGS.named')" >"$custom"

      url="file://${site}/index.html?custom=$custom"
      args=()
      if [ "''${1:-}" = --cue ]; then
        url="$url&cue=''${2:-morning}"
        args+=(--start-fullscreen)
      fi
      chromium --app="$url" "''${args[@]}" \
        --user-data-dir="''${XDG_DATA_HOME:-$HOME/.local/share}/liturgy-browser" \
        --no-first-run --no-default-browser-check \
        --autoplay-policy=no-user-gesture-required >/dev/null 2>&1 9>&- || true
    '';
  };
in {
  home.packages = [liturgy];
  programs.noctalia.extraPackages = [liturgy]; # for the routine's cues

  xdg.desktopEntries.liturgy = {
    name = "Liturgy";
    comment = "Morning and evening liturgy with bells and chants";
    exec = "liturgy";
    icon = "preferences-system-time";
    categories = ["Utility"];
  };
}
