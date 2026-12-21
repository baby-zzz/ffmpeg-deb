# ffmpeg-deb

Minimal, static, **LGPL** FFmpeg as a Debian package `ffmpeg-babyzzz` (amd64, arm64) for Baby Zzz's API, published through the signed APT repository https://baby-zzz.github.io/apt/ (repo https://github.com/baby-zzz/apt).

The API only runs `ffmpeg -y -i <in.jpg|in.png> -vf "scale='min(400,iw):-1'" -pix_fmt yuvj420p out.jpg`, so the build contains only what that needs: decoders `mjpeg` and `png`, encoder `mjpeg`, demuxers `image2`, `jpeg_pipe`, `png_pipe`, muxer `image2`, protocols `file` and `pipe`, filters `scale`, `format`, `null` (plus `testsrc` and the `lavfi` input device for the tests), zlib. No network, no other libraries, no `--enable-gpl`. See `scripts/build.sh`.

- Package: `ffmpeg-babyzzz`, `/usr/bin/ffmpeg`, `/usr/bin/ffprobe`; `Provides`, `Conflicts` and `Replaces: ffmpeg`. Version `<upstream>-1babyzzz<N>`.
- Workflow `build` (daily 01:17 UTC, or by hand): finds the newest FFmpeg **release** on https://ffmpeg.org/releases/ (never git master; `FFMPEG_SERIES` in `config.env` can pin a release branch), builds only when there is no release yet for it, verifies the tarball's PGP signature against the **pinned** FFmpeg release signing key, builds on native runners (`ubuntu-24.04`, `ubuntu-24.04-arm`), runs the tests (the API's command on a JPEG and a PNG, protocols, static link), and creates a GitHub release with both `.deb`, `SHA256SUMS`, the verified source tarball and `.asc` (corresponding source) and the build scripts.
- The APT repository's `publish` workflow collects the releases (it checks every asset against `SHA256SUMS`); this repository holds no secrets and no signing key.

## Pinned key

`keys/ffmpeg-release-key.asc`, fingerprint `FCF9 86EA 15E6 E293 A564 4F10 B432 2F04 D676 58D8` (`FFmpeg release signing key <ffmpeg-devel@ffmpeg.org>`, RSA 2048, created 2011-04-26). Confirmed on 2026-12-21 from https://ffmpeg.org/download.html (the verification example names this key id and `ffmpeg-devel@ffmpeg.org`; the key file is https://ffmpeg.org/ffmpeg-devel.asc) and from keyserver.ubuntu.com (same fingerprint, same uid). Releases may also carry a post-quantum `.pq.asc`; GnuPG cannot check it, so we verify the classic `.asc` only.

## Licence

The scripts in this repository are MIT. The built binaries are FFmpeg, LGPL 2.1 or later; the matching source is attached to each release.
