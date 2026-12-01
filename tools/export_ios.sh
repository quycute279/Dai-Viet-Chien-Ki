#!/usr/bin/env bash
set -euo pipefail

GODOT_BIN="${GODOT_BIN:-/Users/huudung/Downloads/Godot.app/Contents/MacOS/Godot}"

# Preserve Xcode user state (selected device / scheme) across re-exports
TMP_USERDATA=""
if [ -d "build/ios/DaiVietChienKi.xcodeproj/xcuserdata" ]; then
	TMP_USERDATA="$(mktemp -d)"
	cp -R "build/ios/DaiVietChienKi.xcodeproj/xcuserdata" "$TMP_USERDATA/"
fi

rm -rf build/ios
mkdir -p build/ios

"$GODOT_BIN" --headless --path . --export-debug "iOS" build/ios/DaiVietChienKi.xcodeproj

# 1. Rename Launch Screen storyboard to bust iOS SplashBoard cache from older installs
mv "build/ios/DaiVietChienKi/Launch Screen.storyboard" "build/ios/DaiVietChienKi/LaunchScreenDAN9.storyboard"
sed -i '' 's|<string>Launch Screen</string>|<string>LaunchScreenDAN9</string>|g' "build/ios/DaiVietChienKi/DaiVietChienKi-Info.plist"
sed -i '' 's|Launch Screen.storyboard|LaunchScreenDAN9.storyboard|g' "build/ios/DaiVietChienKi.xcodeproj/project.pbxproj"

# 2. Godot 4.7.2 ios-simulator libgodot.a is x86_64 while ios-device is arm64;
#    configure target & project build settings so both iPhone (arm64) and Simulator (x86_64) link cleanly.
python3 - << 'PY'
p = "build/ios/DaiVietChienKi.xcodeproj/project.pbxproj"
s = open(p).read()
replacement = (
	'ARCHS = arm64;\n'
	'\t\t\t\t"ARCHS[sdk=iphonesimulator*]" = x86_64;\n'
	'\t\t\t\t"EXCLUDED_ARCHS[sdk=iphonesimulator*]" = arm64;\n'
	'\t\t\t\t"ONLY_ACTIVE_ARCH[sdk=iphonesimulator*]" = NO;'
)
s = s.replace('ARCHS = "arm64";', replacement)
s = s.replace('ARCHS = arm64;', replacement)
open(p, "w").write(s)
PY

if [ -n "$TMP_USERDATA" ] && [ -d "$TMP_USERDATA/xcuserdata" ]; then
	cp -R "$TMP_USERDATA/xcuserdata" "build/ios/DaiVietChienKi.xcodeproj/"
	rm -rf "$TMP_USERDATA"
fi

echo "iOS Xcode project exported cleanly to build/ios/DaiVietChienKi.xcodeproj"
