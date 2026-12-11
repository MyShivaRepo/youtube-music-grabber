#!/bin/bash
# Télécharge yt-dlp (universel) et Deno (Apple Silicon et Intel), aux versions
# épinglées, et vérifie leurs empreintes.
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
