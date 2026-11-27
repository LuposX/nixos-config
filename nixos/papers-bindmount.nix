# Makes the papers of the `llm-fault-injection` repo (the real, git-tracked
# copy) appear at all other paths where papers are needed, e.g. inside the
# Syncthing-synced Notes tree. A bind mount shows the *same* directory at
# multiple paths, so every copy is always perfectly in sync and every program
# (git, Syncthing, other devices) sees real files - no symlinks involved.
#
# Deleting a file in any of these paths deletes it everywhere (it is one
# directory). The mount points must not contain files that are still needed;
# anything already there is shadowed (hidden) while the mount is active.
{
  config,
  lib,
  ...
}: let
  home = "/home/${config.var.username}";
  realPapers = "${home}/Projects/llm-fault-injection/Papers";

  # All paths that should behave as the one real Papers folder.
  paperMountPoints = [
    "${home}/Projects/Notes/University/Master/Semester_1/PraxisDerForschung/Papers"
    "${home}/Projects/Notes/University/Master/Semester_2/PSE/Papers"
  ];
in {
  fileSystems = lib.listToAttrs (map (mountPoint: {
    name = mountPoint;
    value = {
      device = realPapers;
      fsType = "none"; # required for bind mounts
      options = ["bind"];
    };
  }) paperMountPoints);
}
