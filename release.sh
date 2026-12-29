#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
: "${SIGN_ID:?Set SIGN_ID to a Developer ID Application identity}"
: "${NOTARY_PROFILE:?Set NOTARY_PROFILE to the notarytool keychain profile}"
[[ "$SIGN_ID" == "Developer ID Application: "* ]] || { echo "Expected a Developer ID Application identity"; exit 1; }
export SIGN_ID
./build.sh
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
app=build/PounceCat.app
xcrun notarytool submit "dist/PounceCat-$version-signed.zip" --keychain-profile "$NOTARY_PROFILE" --wait --output-format plist >build/notary.plist
plutil -p build/notary.plist
[[ "$(plutil -extract status raw build/notary.plist)" == Accepted ]] || exit 1
xcrun stapler staple "$app"
xcrun stapler validate "$app"
codesign --verify --strict --all-architectures --verbose=2 "$app"
spctl --assess --type execute -vv "$app"
out="dist/PounceCat-$version.zip"
rm -f "$out"
(cd build && /usr/bin/zip -qry "../$out" PounceCat.app)
check=$(mktemp -d)
trap 'rm -rf "$check"' EXIT
unzip -q "$out" -d "$check"
xcrun stapler validate "$check/PounceCat.app"
codesign --verify --strict --all-architectures "$check/PounceCat.app"
(cd dist && shasum -a 256 "PounceCat-$version.zip" | tee "PounceCat-$version.zip.sha256")
