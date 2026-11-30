#!/bin/sh
# ffmpeg 9.0.1, LGPL, static, with LAME (LGPL) for MP3: ffmpeg and ffprobe for order's gate setup.
# Run inside alpine (the workflow pins the image). Writes $OUT/ffmpeg-9.0.1-$ARCH.tar.gz.
set -eu
VERSION=9.0.1
SOURCE_SHA256=cf38e0e28c7e5605942c4a77755349b0145804a397af37eb1fb4c77cb237f635
: "${ARCH:?linux-amd64 or linux-arm64}" "${OUT:?where the archive goes}"

apk add --no-cache build-base nasm pkgconf curl xz tar lame-dev
work=$(mktemp -d)
cd "$work"
curl -fsSL -o "ffmpeg-$VERSION.tar.xz" "https://ffmpeg.org/releases/ffmpeg-$VERSION.tar.xz"
echo "$SOURCE_SHA256  ffmpeg-$VERSION.tar.xz" | sha256sum -c -
tar -xJf "ffmpeg-$VERSION.tar.xz"
cd "ffmpeg-$VERSION"

# LGPL only: no --enable-gpl, no --enable-nonfree. Nothing autodetected from the build box:
# the codecs are ffmpeg's own (FLAC, ALAC, AAC, Opus, PCM, MP3 decode and the rest), and
# LAME (LGPL) for MP3 encoding, linked statically from alpine's lame-dev.
./configure \
  --disable-autodetect --disable-debug --disable-doc --disable-ffplay --enable-libmp3lame \
  --disable-shared --enable-static \
  --extra-cflags=-static --extra-ldflags=-static --pkg-config-flags=--static
grep -q '^#define CONFIG_GPL 0' config.h
grep -q '^#define CONFIG_NONFREE 0' config.h
make -j"$(nproc)"

dir="ffmpeg-$VERSION-$ARCH"
mkdir -p "$work/$dir"
cp ffmpeg ffprobe LICENSE.md COPYING.LGPLv2.1 "$work/$dir/"
strip "$work/$dir/ffmpeg" "$work/$dir/ffprobe"
"$work/$dir/ffmpeg" -version | head -1 | grep -qF "ffmpeg version $VERSION"
"$work/$dir/ffmpeg" -hide_banner -encoders | grep -q libmp3lame
mkdir -p "$OUT"
tar --sort=name --owner=0 --group=0 --numeric-owner --mtime=@0 -C "$work" -czf "$OUT/$dir.tar.gz" "$dir"
cp "$work/ffmpeg-$VERSION.tar.xz" LICENSE.md COPYING.LGPLv2.1 "$OUT/"
