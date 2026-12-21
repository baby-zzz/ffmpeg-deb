#!/usr/bin/env bash
# Prints the newest FFmpeg release version (never git master, never a snapshot).
set -euo pipefail
cd "$(dirname "$0")/.."
. ./config.env
series="${FFMPEG_SERIES:-}"
list=$(curl -fsS --retry 3 https://ffmpeg.org/releases/)
if [ -n "$series" ]; then
  re="^ffmpeg-${series//./\\.}(\\.[0-9]+)*\\.tar\\.xz$"
else
  re='^ffmpeg-[0-9]+(\.[0-9]+)+\.tar\.xz$'
fi
v=$(printf '%s\n' "$list" | grep -oE 'ffmpeg-[0-9]+(\.[0-9]+)+\.tar\.xz' | sort -u | grep -E "$re" | sed -E 's/^ffmpeg-//; s/\.tar\.xz$//' | sort -V | tail -1)
[ -n "$v" ] || { echo "no FFmpeg release found (series '$series')" >&2; exit 1; }
echo "$v"
