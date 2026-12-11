#!/bin/bash
# Télécharge yt-dlp (universel), Deno et FFmpeg (Apple Silicon et Intel), aux
# versions épinglées, et vérifie leurs empreintes.
set -euo pipefail
cd "$(dirname "$0")"
YTDLP=2026.12.06
DENO=v2.9.9
rm -rf vendor && mkdir -p vendor/dl vendor/yt-dlp
cd vendor/dl
curl -sSfLO "https://github.com/yt-dlp/yt-dlp/releases/download/$YTDLP/yt-dlp_macos.zip"
curl -sSfLO "https://github.com/yt-dlp/yt-dlp/releases/download/$YTDLP/SHA2-256SUMS"
grep ' yt-dlp_macos.zip$' SHA2-256SUMS | shasum -a 256 -c -
unzip -q yt-dlp_macos.zip -d ../yt-dlp
for cpu in aarch64 x86_64; do
  zip="deno-$cpu-apple-darwin.zip"
  curl -sSfLO "https://github.com/denoland/deno/releases/download/$DENO/$zip"
  curl -sSfLO "https://github.com/denoland/deno/releases/download/$DENO/$zip.sha256sum"
  shasum -a 256 -c "$zip.sha256sum"
  unzip -q "$zip" -d "../deno-$cpu"
done
# FFmpeg : binaires statiques de ffmpeg.martin-riedl.de
while read -r cpu path name sha; do
  mkdir -p "../ffmpeg-$cpu"
  curl -sSfL -o "$cpu-$name.zip" "https://ffmpeg.martin-riedl.de/download/macos/$path/$name.zip"
  echo "$sha  $cpu-$name.zip" | shasum -a 256 -c -
  unzip -q "$cpu-$name.zip" -d "../ffmpeg-$cpu"
done <<'LIST'
aarch64 arm64/1795207104_9.1 ffmpeg 1f66e9a690a7f1c9e60b012379f8869c11818d1797f45b21dbb2f2564ba61ae1
aarch64 arm64/1795207104_9.1 ffprobe 6ef2df5f575042923a28537ab37adf936f28bf3e7b85de23a1447ed447ec1dbd
x86_64 amd64/1795212433_9.1 ffmpeg 35b3d82cccc2c1d644d49d15f5e57eb913a08ef68f798042c90eecec62c51f1e
x86_64 amd64/1795212433_9.1 ffprobe 41ca7b7cba7992e33f1da3f1bf54db8ec103a4d387b1bfac3162062e8b1074ad
LIST
