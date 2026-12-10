{
  config,
  lib,
  pkgs,
  pkgsStable,
  ...
}: let
  # Ren'Py games under steam-run need libXmu/libGLU that are missing from the
  # steam runtime; this wrapper injects them via LD_LIBRARY_PATH.
  steam-run-renpy = pkgs.writeShellScriptBin "steam-run-renpy" ''
    exec ${pkgs.steam-run}/bin/steam-run env LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath [pkgs.libxmu pkgs.libGLU]}" "$@"
  '';
in {
  # steam temporarily disabled (its fhsenv container chain blocked rebuilds
  # via the broken nanoemoji fetch; re-enable after `nix flake update`)
  # programs.steam.enable = true;
  programs.gamescope.enable = true;
  programs.gamemode.enable = true;

  # Ren'Py games under steam-run need libXmu/libGLU that are missing from the
  # steam runtime; this wrapper injects them via LD_LIBRARY_PATH.
  environment.systemPackages = with pkgs;
    [
      lutris
      mesa-demos
      steam-run
      steam-run-renpy
      wine-wayland
      protonup-qt
    ]
    ++ (with pkgsStable; [
      ]);
}
