#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
	echo "ERROR: iOS builds require macOS and Xcode."
	exit 1
fi

GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$GODOT_BIN" ]]; then echo "ERROR: Godot 4.8 not found at $GODOT_BIN"; exit 1; fi
if [[ ! -d "$HOME/Library/Application Support/Godot/export_templates/4.8.stable" ]]; then echo "ERROR: Godot 4.8 export templates are missing"; exit 1; fi
command -v xcodebuild >/dev/null || { echo "ERROR: Xcode is missing"; exit 1; }

"$GODOT_BIN" --headless --path . --editor --quit
"$GODOT_BIN" --headless --path . --script tests/run_tests.gd
mkdir -p build/ios
"$GODOT_BIN" --headless --path . --export-release "iOS" build/ios/MICROVERSE.xcodeproj

echo "Unsigned Xcode project exported to build/ios/MICROVERSE.xcodeproj"
if [[ -z "${IOS_P12_BASE64:-}" || -z "${IOS_PROVISION_PROFILE_BASE64:-}" ]]; then
	echo "Signing not configured. Configure Apple secrets before IPA export."
	exit 0
fi
echo "Signed local IPA workflow requires Apple credentials and provisioning setup."
