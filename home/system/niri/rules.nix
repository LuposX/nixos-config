{
  ...
}:

{
  programs.niri.settings = {
    workspaces = {
      "01-browser" = { name = "browser"; };
      "02-terminal" = { name = "terminal"; };
      "03-code" = { name = "code"; };
      "04-music" = { name = "music"; };
    };

    layer-rules = [
      {
        # Set the overview wallpaper on the backdrop
        matches = [
          {
            namespace = "^noctalia-wallpaper*";
          }
        ];
        place-within-backdrop = true;
      }
    ];

    window-rules = [
      {
        # Mirror window (mirror-mirror plugin): keep focus on the laptop screen
        matches = [
          { app-id = "^at\\.yrlf\\.wl_mirror$"; }
        ];
        open-focused = false;
      }

      {
        matches = [
          { app-id = "spotify"; at-startup = true; }
        ];
        open-on-workspace = "music";
      }

      {
        matches = [
          { app-id = "librewolf"; at-startup = true; }
        ];
        open-on-workspace = "browser";
      }

      {
        matches = [
          { app-id = "blueman-manager"; }
        ];
        open-on-workspace = "music";
      }

      {
        matches = [
          { app-id = "firefox"; title = "^Picture-in-Picture$"; }
          { app-id = "librewolf"; title = "^Picture-in-Picture$"; }
        ];
        open-floating = true;
        default-column-width = { fixed = 480; };
        default-window-height = { fixed = 270; };
        default-floating-position = { x = 32; y = 32; relative-to = "bottom-left"; };
      }

      {
        matches = [ { } ];
        geometry-corner-radius = {
          top-left = 4.0;
          top-right = 4.0;
          bottom-left = 4.0;
          bottom-right = 4.0;
        };
        clip-to-geometry = true;
      }
    ];
  };
}
