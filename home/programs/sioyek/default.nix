# Sioyek — PDF viewer designed for research papers and technical books
# Keyboard-driven, vim-like, with true keyboard text selection (visual mode)
{
  pkgs,
  lib,
  ...
}: {
  programs.sioyek = {
    enable = true;

    # Keybindings  →  ~/.config/sioyek/keys_user.config
    bindings = {
      # Vim-style movement (arrow keys also work by default)
      # Arrow keys always scroll. By default sioyek binds <up>/<down> (and j/k)
      # to move_visual_mark_* while the ruler is active, e.g. right after a
      # synctex forward search from VimTeX. Move those to Ctrl+j/k instead.
      move_down = ["j" "<down>"];
      move_up = ["k" "<up>"];
      move_visual_mark_down = "<C-j>";
      move_visual_mark_up = "<C-k>";
      move_left = "h";
      move_right = "l";

      # Screen up/down (like Ctrl-d / Ctrl-u in vim)
      screen_down = "J";
      screen_up = "K";

      close_visual_mark = "<esc>";

      # Visual mode text selection
      keyboard_select = "v";
      copy = "y";

      # Table of contents
      goto_toc = "t";

      # Presentation mode
      toggle_presentation_mode = "F5";

      # Quit
      quit = "q";
    };

    # Preferences  →  ~/.config/sioyek/prefs_user.config
    config = {
      # ── Behaviour ─────────────────────────────────────
      # NOTE: scroll_step, selection_clipboard and synctex were removed in
      # sioyek 2.0.0. Scrolling is controlled by vertical/horizontal_move_amount,
      # copy commands go to the clipboard, and synctex is toggled with the
      # `toggle_synctex` key (F4 by default).
      use_legacy_keybinds = "0"; # modern key parser (single-char binds)
      should_launch_new_window = "1"; # open new files in a new window
      super_fast_search = "1"; # indexed search (~50MB/1k pages RAM)
      vertical_move_amount = "1.0";
      horizontal_move_amount = "1.0";
      move_screen_ratio = "0.5"; # screen_down moves half a screen

      # ── Reading aids ──────────────────────────────────
      ruler_mode = "1"; # rectangle around current line
      ruler_padding = "1.0";
      create_table_of_contents_if_not_exists = "1";
      keyboard_select_font_size = "14"; # smaller labels for keyboard_select (v)

      # ── Synctex (LaTeX) ───────────────────────────────
      # synctex is now always available; toggle it with `toggle_synctex` (F4)
      # in sioyek instead of the old `synctex` config option.
      # Forward search (from VimTeX) puts the reading ruler on the target line
      # by default. Off: just flash the line briefly instead.
      use_ruler_to_highlight_synctex_line = "0";

      # ── Stylix workaround ─────────────────────────────
      # sioyek 2.0.0 requires 4-component colors for visual_mark_color, so a
      # 6-digit hex from stylix fails to parse; append an alpha channel.
      visual_mark_color = lib.mkForce "#3a2d22ff";

      # ── Custom color scheme off by default ────────────
      # Stylix generates the custom colors AND `startup_commands
      # toggle_custom_color`, which re-enables the scheme on every launch.
      # Override just the startup command so sioyek boots with its normal
      # colors; the scheme stays available via toggle_custom_color (F8).
      startup_commands = lib.mkForce [ ];
    };
  };
}
