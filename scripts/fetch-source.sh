#!/usr/bin/env bash
# fetch-source.sh <version> <outdir>: downloads ffmpeg-<version>.tar.xz and its .asc from ffmpeg.org and
# verifies the signature against the pinned FFmpeg release signing key (keys/). Fails closed.
set -euo pipefail
v="$1"; out="$2"
root="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$out"; cd "$out"
t="ffmpeg-$v.tar.xz"
curl -fsSL --retry 3 -O "https://ffmpeg.org/releases/$t" -O "https://ffmpeg.org/releases/$t.asc"
want=$(tr -d ' \n' < "$root/keys/ffmpeg-release-key.fingerprint")
gh=$(mktemp -d); trap 'rm -rf "$gh"' EXIT; chmod 700 "$gh"
export GNUPGHOME="$gh"
gpg --batch --import "$root/keys/ffmpeg-release-key.asc" 2>/dev/null
have=$(gpg --batch --with-colons --list-keys | awk -F: '$1=="fpr"{print $10; exit}')
[ "$have" = "$want" ] || { echo "pinned key file has fingerprint $have, expected $want" >&2; exit 1; }
gpg --batch --export > "$gh/pinned.gpg"
st=$(gpgv --status-fd 1 --keyring "$gh/pinned.gpg" "$t.asc" "$t" 2>/dev/null) || { echo "signature check FAILED for $t" >&2; exit 1; }
printf '%s\n' "$st" | grep -q '^\[GNUPG:\] GOODSIG ' || { echo "no good signature for $t" >&2; exit 1; }
printf '%s\n' "$st" | grep -E '^\[GNUPG:\] VALIDSIG ' | grep -q " $want\$" || { echo "signature not made by pinned key $want" >&2; exit 1; }
echo "OK: $t is signed by $want"
