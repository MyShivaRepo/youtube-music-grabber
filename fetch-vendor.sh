#!/bin/bash
# Télécharge yt-dlp et Deno (versions épinglées) et vérifie leurs empreintes.
set -euo pipefail
cd "$(dirname "$0")"
YTDLP=2026.12.06
DENO=v2.9.9
rm -rf vendor && mkdir -p vendor/dl vendor/yt-dlp vendor/deno
cd vendor/dl
curl -sSfLO "https://github.com/yt-dlp/yt-dlp/releases/download/$YTDLP/yt-dlp_macos.zip"
curl -sSfLO "https://github.com/yt-dlp/yt-dlp/releases/download/$YTDLP/SHA2-256SUMS"
curl -sSfLO "https://github.com/denoland/deno/releases/download/$DENO/deno-aarch64-apple-darwin.zip"
curl -sSfLO "https://github.com/denoland/deno/releases/download/$DENO/deno-aarch64-apple-darwin.zip.sha256sum"
grep ' yt-dlp_macos.zip$' SHA2-256SUMS | shasum -a 256 -c -
shasum -a 256 -c deno-aarch64-apple-darwin.zip.sha256sum
unzip -q yt-dlp_macos.zip -d ../yt-dlp
unzip -q deno-aarch64-apple-darwin.zip -d ../deno
