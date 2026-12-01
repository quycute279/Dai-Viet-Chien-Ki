#!/usr/bin/env bash
set -euo pipefail

GODOT_BIN="${GODOT_BIN:-/Users/huudung/Downloads/Godot.app/Contents/MacOS/Godot}"

rm -rf build/ios
mkdir -p build/ios

"$GODOT_BIN" --headless --path . --export-debug "iOS" build/ios/DaiVietChienKi.xcodeproj

# Rename Launch Screen storyboard to bust iOS SplashBoard cache from older installs
mv "build/ios/DaiVietChienKi/Launch Screen.storyboard" "build/ios/DaiVietChienKi/LaunchScreenDAN9.storyboard"
sed -i '' 's|<string>Launch Screen</string>|<string>LaunchScreenDAN9</string>|g' "build/ios/DaiVietChienKi/DaiVietChienKi-Info.plist"
sed -i '' 's|Launch Screen.storyboard|LaunchScreenDAN9.storyboard|g' "build/ios/DaiVietChienKi.xcodeproj/project.pbxproj"

echo "iOS Xcode project exported cleanly to build/ios/DaiVietChienKi.xcodeproj"
