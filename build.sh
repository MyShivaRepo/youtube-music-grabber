#!/bin/bash
# Construit l'application puis le fichier .dmg dans dist/.
set -euo pipefail
cd "$(dirname "$0")"
[ -x vendor/deno/deno ] && [ -x vendor/yt-dlp/yt-dlp_macos ] || ./fetch-vendor.sh
APP="build/dmg/YouTube Music Grabber.app"
rm -rf build dist && mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" dist
swiftc -O -parse-as-library -target arm64-apple-macos15.0 \
  Sources/*.swift -o "$APP/Contents/MacOS/YouTubeMusicGrabber"
cp Info.plist "$APP/Contents/"
cp -R vendor/yt-dlp vendor/deno "$APP/Contents/Resources/"
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"
ln -s /Applications build/dmg/Applications
hdiutil create -quiet -volname "YouTube Music Grabber" -srcfolder build/dmg \
  -format UDZO dist/YouTubeMusicGrabber.dmg
ls -lh dist
