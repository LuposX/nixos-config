# SongBeamer (church projection software, Windows-only). The vendor ships
# Linux/Wine fixes, but the wayland wine driver hangs its startup: the main
# thread blocks forever in winmm/mmdevapi while querying audio devices, so
# the splash never hands over. Running plain X11 wine (via XWayland) with
# audio drivers disabled in the prefix starts fine. The program lives in
# ~/.wine-songbeamer-x11 (Inno Setup installer with /VERYSILENT).
{
  config,
  lib,
  pkgs,
  ...
}: let
  songbeamer = pkgs.writeShellScriptBin "songbeamer" ''
    exec env WINEPREFIX="$HOME/.wine-songbeamer-x11" \
      ${pkgs.wine}/bin/wine \
      "$HOME/.wine-songbeamer-x11/drive_c/Program Files/SongBeamer/SongBeamer.exe" "$@"
  '';

  songbeamer-desktop = pkgs.makeDesktopItem {
    name = "SongBeamer";
    desktopName = "SongBeamer";
    exec = "${songbeamer}/bin/songbeamer";
    icon = "applications-multimedia";
    categories = [ "AudioVideo" "Utility" ];
    startupNotify = false;
    # SongBeamer's startup blocks on audio-device queries under wine's
    # MMDevice API; without XDG_RUNTIME access to PipeWire it would break
    # differently, so keep network false and let it run in the session.
  };
in {
  environment.systemPackages = [
    pkgs.wine
    songbeamer
    songbeamer-desktop
  ];
}
