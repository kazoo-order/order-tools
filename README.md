# order-tools

Builds of tools kazoo-order/order-sdk's gate setup installs that have no lasting upstream binary, each from a pinned upstream source, by a recipe anyone can run again.

- `ffmpeg/build.sh`: ffmpeg 9.0.1, LGPL, static (`ffmpeg`, `ffprobe`), for linux-amd64 and linux-arm64. The `ffmpeg` workflow builds it on a PR and, dispatched on main, publishes a release: both archives, the source tarball, the licence and `SHA256SUMS`. `ffmpeg-9.0.1-2` (build 2) adds LAME for MP3 encoding; `ffmpeg-9.0.1` stays as it was.

order-sdk pins each archive by its sha256 in `cue/schema/template.cue`'s `#Recipes`.
