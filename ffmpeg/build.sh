#!/bin/sh
# ffmpeg 9.0.1, LGPL, static, with LAME (LGPL) for MP3: ffmpeg and ffprobe for order's gate setup.
# Run inside alpine (the workflow pins the image). Writes $OUT/ffmpeg-9.0.1-$ARCH.tar.gz.
set -eu
VERSION=9.0.1
SOURCE_SHA256=cf38e0e28c7e5605942c4a77755349b0145804a397af37eb1fb4c77cb237f635
LAME=3.100
LAME_SHA256=ddfe36cab873794038ae2c1210557ad34857a4b6bdc515785d1da9e175b1da1e
: "${ARCH:?linux-amd64 or linux-arm64}" "${OUT:?where the archive goes}"

apk add --no-cache build-base nasm pkgconf curl xz tar
work=$(mktemp -d)
cd "$work"
curl -fsSL -o "ffmpeg-$VERSION.tar.xz" "https://ffmpeg.org/releases/ffmpeg-$VERSION.tar.xz"
echo "$SOURCE_SHA256  ffmpeg-$VERSION.tar.xz" | sha256sum -c -
tar -xJf "ffmpeg-$VERSION.tar.xz"

# LAME, LGPL, from its pinned source, static, into $work/lame.
curl -fsSL -o "lame-$LAME.tar.gz" "https://downloads.sourceforge.net/project/lame/lame/$LAME/lame-$LAME.tar.gz"
echo "$LAME_SHA256  lame-$LAME.tar.gz" | sha256sum -c -
tar -xzf "lame-$LAME.tar.gz"
(cd "lame-$LAME" && ./configure --prefix="$work/lame" --disable-shared --enable-static --disable-frontend --disable-decoder && make -j"$(nproc)" && make install)

cd "ffmpeg-$VERSION"

# LGPL only: no --enable-gpl, no --enable-nonfree. Nothing autodetected from the build box:
# the codecs are ffmpeg's own (FLAC, ALAC, AAC, Opus, PCM, MP3 decode and the rest), and
# LAME (LGPL) for MP3 encoding, built above from its pinned source and linked statically.
./configure \
  --disable-autodetect --disable-debug --disable-doc --disable-ffplay --enable-libmp3lame \
  --disable-shared --enable-static \
  --extra-cflags="-static -I$work/lame/include" --extra-ldflags="-static -L$work/lame/lib" --pkg-config-flags=--static
grep -q '^#define CONFIG_GPL 0' config.h
grep -q '^#define CONFIG_NONFREE 0' config.h
make -j"$(nproc)"

dir="ffmpeg-$VERSION-$ARCH"
mkdir -p "$work/$dir"
cp ffmpeg ffprobe LICENSE.md COPYING.LGPLv2.1 "$work/$dir/"
cp "$work/lame-$LAME/COPYING" "$work/$dir/COPYING.lame"
strip "$work/$dir/ffmpeg" "$work/$dir/ffprobe"
"$work/$dir/ffmpeg" -version | head -1 | grep -qF "ffmpeg version $VERSION"
"$work/$dir/ffmpeg" -hide_banner -encoders | grep -q libmp3lame
mkdir -p "$OUT"
tar --sort=name --owner=0 --group=0 --numeric-owner --mtime=@0 -C "$work" -czf "$OUT/$dir.tar.gz" "$dir"
cp "$work/ffmpeg-$VERSION.tar.xz" "$work/lame-$LAME.tar.gz" LICENSE.md COPYING.LGPLv2.1 "$OUT/"
cp "$work/lame-$LAME/COPYING" "$OUT/COPYING.lame"
