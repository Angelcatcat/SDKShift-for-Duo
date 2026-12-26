#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
work="$(mktemp -d -t SDKShiftPreview)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/Payload" dist

xcodebuild -version
xcrun --sdk iphoneos --show-sdk-version
swiftc -parse-as-library Preview/ReleaseTag.swift Preview/ShiftWorkspace.swift \
  Tests/PreviewChecks.swift -o "$work/checks"
"$work/checks"
plutil -lint Preview/*.lproj/Localizable.strings

xcodebuild -project SDKShiftPreview.xcodeproj -target SDKShiftPreview \
  -configuration Release -sdk iphoneos SYMROOT="$work/products" OBJROOT="$work/objects" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=NO build

app="$work/Payload/SDKShiftPreview.app"
ditto "$work/products/Release-iphoneos/SDKShiftPreview.app" "$app"
bin="$app/SDKShiftPreview"
test -x "$bin"
test "$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")" = com.angelcatcat.sdkshift.preview
test "$(plutil -extract CFBundleSupportedPlatforms.0 raw "$app/Info.plist")" = iPhoneOS
test -f "$app/Assets.car"
for lang in en zh-Hans zh-Hant ja ko es fr de vi; do
  test -s "$app/$lang.lproj/Localizable.strings"
done
test ! -e "$app/_CodeSignature" && test ! -e "$app/embedded.mobileprovision" || exit 1
if codesign -d "$bin" 2>/dev/null; then
  echo "Unexpected code signature" >&2
  exit 1
fi
xcrun lipo -verify_arch arm64 "$bin"
file "$bin"
echo "Verified unsigned device app, assets and nine localizations."
name=SDKShift-Preview-unsigned.ipa
(cd "$work" && /usr/bin/zip -qry "$name" Payload)
mv "$work/$name" "dist/$name"
(cd dist && shasum -a 256 "$name" > "$name.sha256" && shasum -a 256 -c "$name.sha256")
