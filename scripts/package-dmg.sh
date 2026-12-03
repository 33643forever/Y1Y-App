#!/bin/bash
set -euo pipefail

usage() {
    echo "Usage: bash scripts/package-dmg.sh [--preview] [output-directory]" >&2
}

preview=false
if [[ ${1:-} == --preview ]]; then
    preview=true
    shift
fi
if [[ $# -gt 1 || ${1:-} == -* ]]; then
    usage
    exit 2
fi

if [[ "$preview" == false ]]; then
    : "${Y1Y_SIGN_IDENTITY:?Set Y1Y_SIGN_IDENTITY to a Developer ID Application identity}"
    : "${Y1Y_NOTARY_PROFILE:?Set Y1Y_NOTARY_PROFILE to a notarytool keychain profile}"
fi

repo=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "${1:-$repo/build/release}" "$repo/build"
output=$(cd "${1:-$repo/build/release}" && pwd)
scratch=$(mktemp -d "${TMPDIR:-/tmp}/y1y-package.XXXXXXXX")
trap 'rm -rf "$scratch"' EXIT
packages="$repo/build/SourcePackages"

xcodebuild \
    -project "$repo/Y1Y.xcodeproj" \
    -scheme Y1Y \
    -configuration Release \
    -destination 'generic/platform=macOS' \
    -derivedDataPath "$scratch/DerivedData" \
    -clonedSourcePackagesDirPath "$packages" \
    -disableAutomaticPackageResolution \
    'ARCHS=arm64 x86_64' ONLY_ACTIVE_ARCH=NO \
    CODE_SIGNING_ALLOWED=NO ENABLE_APP_SANDBOX=NO build

stage="$scratch/stage"
mkdir "$stage"
app="$stage/Y1Y.app"
ditto --norsrc --noextattr --noqtn \
    "$scratch/DerivedData/Build/Products/Release/Y1Y.app" "$app"
xattr -cr "$app"
for architecture in arm64 x86_64; do
    xcrun lipo -verify_arch "$architecture" "$app/Contents/MacOS/Y1Y"
done
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")

licenses="$app/Contents/Resources/Licenses"
mkdir "$licenses"
cp -X "$repo/LICENSE" "$licenses/Y1Y-MIT.txt"
cp -X "$packages/checkouts/swift-markdown/LICENSE.txt" "$licenses/swift-markdown-LICENSE.txt"
cp -X "$packages/checkouts/swift-markdown/NOTICE.txt" "$licenses/swift-markdown-NOTICE.txt"
cp -X "$packages/checkouts/swift-cmark/COPYING" "$licenses/swift-cmark-COPYING.txt"

name="Y1Y-$version-macOS-universal"
if [[ "$preview" == true ]]; then
    name="$name-preview"
    codesign --force --entitlements "$repo/Y1Y/Y1Y.entitlements" --sign - "$app"
else
    codesign --force --options runtime --timestamp \
        --entitlements "$repo/Y1Y/Y1Y.entitlements" --sign "$Y1Y_SIGN_IDENTITY" "$app"
fi
codesign --verify --strict --deep "$app"

ln -s /Applications "$stage/Applications"
image="$scratch/$name.dmg"
hdiutil create -volname Y1Y -srcfolder "$stage" -fs HFS+ -format UDZO "$image"

if [[ "$preview" == false ]]; then
    codesign --timestamp --sign "$Y1Y_SIGN_IDENTITY" "$image"
    xcrun notarytool submit "$image" --keychain-profile "$Y1Y_NOTARY_PROFILE" --wait
    xcrun stapler staple "$image"
    xcrun stapler validate "$image"
fi
hdiutil verify "$image"

(cd "$scratch" && shasum -a 256 "$name.dmg" > "$name.dmg.sha256")
mv "$image" "$scratch/$name.dmg.sha256" "$output/"
printf '\nCreated %s\n' "$output/$name.dmg"
