#!/usr/bin/env bash
# Rename all files in a folder to short random letter names, keeping extensions.
# Usage: rename-screenshots.sh [folder]   (default: ~/Pictures/Screenshots)

set -euo pipefail

dir="${1:-$HOME/Pictures/Screenshots}"

if [ ! -d "$dir" ]; then
  echo "Not a directory: $dir" >&2
  exit 1
fi

len=8
pool='abcdefghijklmnopqrstuvwxyz'

for f in "$dir"/*; do
  [ -f "$f" ] || continue

  ext="${f##*.}"
  name="${f##*/}"
  # no extension -> don't add a dot
  suffix=""
  if [ "$ext" != "$name" ]; then
    suffix=".$ext"
  fi

  # generate a random name, retry on collision
  while :; do
    new=""
    for _ in $(seq "$len"); do
      new+="${pool:RANDOM % 26:1}"
    done
    target="$dir/$new$suffix"
    [ ! -e "$target" ] && break
  done

  mv -- "$f" "$target"
  echo "$name -> $new$suffix"
done
