#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=build/PounceCat.app
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
mkdir -p build/PounceCat.iconset dist
swiftc Sources/Kitten.swift Tools/Art.swift -o build/art
build/art
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
iconutil -c icns build/PounceCat.iconset -o "$app/Contents/Resources/PounceCat.icns"
cp Info.plist "$app/Contents/"
for arch in arm64 x86_64; do
    swiftc -O -target "$arch-apple-macosx13.0" Sources/*.swift -o "build/cat-$arch"
done
bin="$app/Contents/MacOS/PounceCat"
lipo -create build/cat-{arm64,x86_64} -output "$bin"
lipo "$bin" -verify_arch arm64 x86_64
if [[ -n "${SIGN_ID:-}" ]]; then
    codesign --force --options runtime --timestamp --sign "$SIGN_ID" "$app"
    label=signed
else
    codesign --force --options runtime --sign - "$app"
    label=test
fi
codesign --verify --strict --all-architectures --verbose=2 "$app"
out="dist/PounceCat-$version-$label.zip"
rm -f "$out"
(cd build && /usr/bin/zip -qry "../$out" PounceCat.app)
shasum -a 256 "$out"
