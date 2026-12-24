#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
command -v xcodebuild >/dev/null || { echo 'Cần Mac có Xcode.' >&2; exit 1; }
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
xcodebuild -project Nova3105/Nova3105.xcodeproj -target Nova3105 -configuration Release -sdk iphoneos CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO ARCHS=arm64 ONLY_ACTIVE_ARCH=NO CONFIGURATION_BUILD_DIR="$work/Payload" OBJROOT="$work/obj" SYMROOT="$work/sym" build
for src in Nova3105/Bundled/*.3105; do
    cmp "$src" "$work/Payload/Nova3105.app/Bundled/${src##*/}"
done
cd "$work"
test -s Payload/Nova3105.app/Nova3105
plutil -lint Payload/Nova3105.app/Info.plist
zip -qry Nova3105-unsigned.ipa Payload/Nova3105.app
unzip -tq Nova3105-unsigned.ipa
mv Nova3105-unsigned.ipa "$OLDPWD/"
