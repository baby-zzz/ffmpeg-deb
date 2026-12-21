#!/usr/bin/env bash
# build.sh <version> <revision> <workdir>: builds a minimal static LGPL ffmpeg/ffprobe and packages
# ffmpeg-babyzzz_<version>-1babyzzz<revision>_<arch>.deb into <workdir>/out. Run on the target architecture
# (needs build-essential, nasm on x86, zlib1g-dev, pkg-config, xz-utils, gnupg, curl).
set -euo pipefail
v="$1"; rev="$2"; work="$3"
root="$(cd "$(dirname "$0")/.." && pwd)"
arch=$(dpkg --print-architecture)
mkdir -p "$work/src" "$work/out"; work=$(cd "$work" && pwd)
"$root/scripts/fetch-source.sh" "$v" "$work/src"
cd "$work"
rm -rf build && mkdir build && tar -xJf "src/ffmpeg-$v.tar.xz" -C build --strip-components=1
cd build
./configure \
  --prefix=/usr --disable-everything --disable-autodetect --disable-network --disable-doc --disable-debug \
  --disable-shared --enable-static --enable-pic \
  --disable-ffplay --enable-ffmpeg --enable-ffprobe \
  --enable-zlib \
  --enable-decoder=mjpeg,png,wrapped_avframe,rawvideo --enable-encoder=mjpeg \
  --enable-parser=mjpeg,png \
  --enable-demuxer=image2,jpeg_pipe,png_pipe --enable-muxer=image2 \
  --enable-protocol=file,pipe \
  --enable-filter=buffer,buffersink,scale,format,null,testsrc --enable-indev=lavfi \
  --extra-ldflags="-static" --pkg-config-flags="--static" \
  --extra-version="babyzzz" > "$work/configure.log" 2>&1 || { tail -50 "$work/configure.log"; exit 1; }
make -j"$(nproc)"
pkg="ffmpeg-babyzzz"; ver="$v-1babyzzz$rev"
d="$work/pkgroot"; rm -rf "$d"; mkdir -p "$d/DEBIAN" "$d/usr/bin" "$d/usr/share/doc/$pkg"
install -m 0755 -s ffmpeg ffprobe "$d/usr/bin/"
cp COPYING.LGPLv2.1 COPYING.LGPLv3 "$d/usr/share/doc/$pkg/" 2>/dev/null || true
conf=$(./ffmpeg -version | sed -n 's/^configuration: //p')
cat > "$d/usr/share/doc/$pkg/copyright" <<C
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: FFmpeg
Source: https://ffmpeg.org/releases/ffmpeg-$v.tar.xz

Files: *
Copyright: the FFmpeg developers
License: LGPL-2.1+
 FFmpeg is built here without --enable-gpl and without --enable-nonfree, so the programs are licensed under
 the GNU Lesser General Public License, version 2.1 or later. The full texts are in COPYING.LGPLv2.1 and
 COPYING.LGPLv3 next to this file (or /usr/share/common-licenses/LGPL-2.1 on Debian and Ubuntu).
 The corresponding source (the verified upstream tarball and its signature) is attached to the GitHub release
 https://github.com/baby-zzz/ffmpeg-deb/releases/tag/v$ver and available from https://ffmpeg.org/releases/.
 The build script is scripts/build.sh in https://github.com/baby-zzz/ffmpeg-deb.
 The binaries are statically linked with zlib (zlib license) and the GNU C library (LGPL-2.1+).
C
cat > "$d/usr/share/doc/$pkg/README.Debian" <<R
Minimal static FFmpeg $v for Baby Zzz's API: JPEG and PNG in, JPEG out, protocols file and pipe only.
Configuration: $conf
R
size=$(du -sk "$d/usr" | cut -f1)
cat > "$d/DEBIAN/control" <<C
Package: $pkg
Version: $ver
Architecture: $arch
Maintainer: Baby Zzz's APT Repository <apt@babyzzz.app>
Installed-Size: $size
Section: video
Priority: optional
Provides: ffmpeg
Conflicts: ffmpeg
Replaces: ffmpeg
Homepage: https://github.com/baby-zzz/ffmpeg-deb
Description: Minimal static FFmpeg (LGPL) for JPEG/PNG thumbnails
 ffmpeg and ffprobe $v built from the signature-verified upstream release,
 statically linked, LGPL only, with only the JPEG and PNG decoders, the JPEG
 encoder, the image2 muxer and demuxers, the scale and format filters and the
 file and pipe protocols. No network access.
C
chmod -R go-w "$d"; find "$d" -type d -exec chmod 0755 {} +
dpkg-deb --root-owner-group -Zxz --build "$d" "$work/out/${pkg}_${ver}_${arch}.deb"
ls -l "$work/out"
