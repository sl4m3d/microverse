#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
TEMPLATE_DIR="$HOME/Library/Application Support/Godot/export_templates/${VERSION}.stable"
GODOT="${GODOT4_EXECUTABLE:-}"

if [[ -z "$GODOT" || ! -x "$GODOT" ]]; then
  for candidate in "/Applications/Godot.app/Contents/MacOS/Godot" "$HOME/Applications/Godot.app/Contents/MacOS/Godot"; do
    if [[ -x "$candidate" ]]; then GODOT="$candidate"; break; fi
  done
fi

if [[ -z "$GODOT" || ! -x "$GODOT" ]]; then
  echo "Godot ${VERSION} executable not found. Set GODOT4_EXECUTABLE." >&2
  exit 1
fi

if ! command -v xcodebuild >/dev/null 2>&1 || ! command -v xcrun >/dev/null 2>&1; then
  echo "Xcode command line tools are required on the macOS runner." >&2
  exit 1
fi

if [[ ! -f "$TEMPLATE_DIR/ios.zip" ]]; then
  echo "Matching Godot ${VERSION} iOS export templates are missing at: $TEMPLATE_DIR" >&2
  exit 1
fi

xcodebuild -version
"$GODOT" --version
echo "Godot: $GODOT"
echo "Templates: $TEMPLATE_DIR"
