#!/bin/sh
# ffmpeg 9.0.1, LGPL, static: ffmpeg and ffprobe for order's gate setup.
# Run inside alpine (the workflow pins the image). Writes $OUT/ffmpeg-9.0.1-linux-$ARCH.tar.gz.
set -eu
VERSION=9.0.1
SOURCE_SHA256=cf38e0e28c7e5605942c4a77755349b0145804a397af37eb1fb4c77cb237f635
: "${ARCH:?linux-amd64 or linux-arm64}" "${OUT:?where the archive goes}"

apk add --no-cache build-base nasm pkgconf curl xz tar
work=$(mktemp -d)
cd "$work"
curl -fsSL -o "ffmpeg-$VERSION.tar.xz" "https://ffmpeg.org/releases/ffmpeg-$VERSION.tar.xz"
echo "$SOURCE_SHA256  ffmpeg-$VERSION.tar.xz" | sha256sum -c -
tar -xJf "ffmpeg-$VERSION.tar.xz"
cd "ffmpeg-$VERSION"

# LGPL only: no --enable-gpl, no --enable-nonfree. Nothing autodetected from the build box:
# the codecs are ffmpeg's own (FLAC, ALAC, AAC, Opus, PCM, MP3 decode and the rest).
./configure \
  --disable-autodetect --disable-debug --disable-doc --disable-ffplay \
  --disable-shared --enable-static \
  --extra-cflags=-static --extra-ldflags=-static --pkg-config-flags=--static
grep -q '^#define CONFIG_GPL 0' config.h
grep -q '^#define CONFIG_NONFREE 0' config.h
make -j"$(nproc)"

dir="ffmpeg-$VERSION-linux-$ARCH"
mkdir -p "$work/$dir"
cp ffmpeg ffprobe LICENSE.md COPYING.LGPLv2.1 "$work/$dir/"
strip "$work/$dir/ffmpeg" "$work/$dir/ffprobe"
"$work/$dir/ffmpeg" -version | head -1 | grep -qF "ffmpeg version $VERSION"
mkdir -p "$OUT"
tar --sort=name --owner=0 --group=0 --numeric-owner --mtime=@0 -C "$work" -czf "$OUT/$dir.tar.gz" "$dir"
cp "$work/ffmpeg-$VERSION.tar.xz" LICENSE.md COPYING.LGPLv2.1 "$OUT/"
