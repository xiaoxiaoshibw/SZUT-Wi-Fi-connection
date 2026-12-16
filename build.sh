#!/bin/bash
set -eu
app="work/SZUT 校园网认证.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" work/Campus.iconset
cp Info.plist "$app/Contents/"
clang -target arm64-apple-macos14 -Oz -Wall -fblocks Watch.c -framework IOKit -o "$app/Contents/MacOS/SZUTWatch"
codesign -s - --force "$app/Contents/MacOS/SZUTWatch"
swiftc -target arm64-apple-macosx14.0 -parse-as-library App.swift Worker.swift -o "$app/Contents/MacOS/SZUT"
swift icon.swift
for i in 16 32 128 256 512; do
 for s in 1 2; do
 suffix=""
 if [[ $s == 2 ]]; then suffix="@2x"; fi
 sips -z $((i*s)) $((i*s)) work/icon.png --out "work/Campus.iconset/icon_${i}x${i}${suffix}.png" >/dev/null
 done
done
iconutil -c icns work/Campus.iconset -o "$app/Contents/Resources/Campus.icns"
codesign -s - --force "$app"
codesign --verify --strict "$app"
ditto -c -k --keepParent "$app" SZUT-Mac-arm64.zip
