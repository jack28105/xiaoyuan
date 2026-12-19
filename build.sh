#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="小圆.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
cp assets/{mint,jk,work,maid}.png "$app/Contents/Resources/"
tmp=$(mktemp -d)
icons="$tmp/AppIcon.iconset"
mkdir "$icons"
for n in 16 32 128 256 512; do
  sips -z "$n" "$n" assets/AppIcon.png --out "$icons/icon_${n}x${n}.png" >/dev/null
  sips -z "$((2*n))" "$((2*n))" assets/AppIcon.png --out "$icons/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/AppIcon.icns"
rm -f "$icons"/icon_*.png
rmdir "$icons" "$tmp"
swiftc -parse-as-library Desktop.swift Voice.swift Yuan.swift -o "$app/Contents/MacOS/Yuan"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
