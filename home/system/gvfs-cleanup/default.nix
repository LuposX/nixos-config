# Fixes stale gvfs FUSE mounts at ~/.gvfs.
# When gvfsd-fuse dies without unmounting (crash, session restart, update),
# ~/.gvfs stays mounted with a dead transport and every access fails with
# "Transport endpoint is not connected". The live mount is at
# /run/user/$UID/gvfs, so the stale one can be lazily unmounted safely.
# Runs once at session start and every 10 minutes afterwards.
{
  pkgs,
  ...
}: {
  systemd.user.services.gvfs-cleanup = {
    Unit = {
      Description = "Unmount stale gvfs FUSE mount at ~/.gvfs";
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.bash}/bin/bash -c ''"
        + "if ${pkgs.util-linux}/bin/mountpoint -q \"\$HOME/.gvfs\""
        + " && ! ${pkgs.coreutils}/bin/ls \"\$HOME/.gvfs\" >/dev/null 2>&1; then"
        + " ${pkgs.fuse3}/bin/fusermount3 -u -z \"\$HOME/.gvfs\""
        + " || /run/wrappers/bin/umount -l \"\$HOME/.gvfs\"; fi''";
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };

  systemd.user.timers.gvfs-cleanup = {
    Unit = {
      Description = "Periodically unmount stale gvfs FUSE mount at ~/.gvfs";
    };
    Timer = {
      Unit = "gvfs-cleanup.service";
      OnCalendar = "*:0/10";
    };
    Install = {
      WantedBy = [ "timers.target" ];
    };
  };
}
