#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
BUILD="$ROOT/build"
ANDROID="$BUILD/android"
DIST="$ROOT/dist"
cd "$ROOT"

"$GODOT_BIN" --version | grep -q "3.6.3" || {
  echo "Project Outlands export requires Godot 3.6.3 Standard." >&2
  exit 1
}

# Build the same sound assets used by CI releases.
python3 "$ROOT/scripts/generate_audio_assets.py"

# Export Windows builds first. Keep PCK and any generated runtime DLLs with the EXE.
for ARCH in x86 x86_64; do
  mkdir -p "$BUILD/windows-$ARCH"
  "$GODOT_BIN" --path "$ROOT" --export "Windows $ARCH" "$BUILD/windows-$ARCH/ProjectOutlands.exe"
  test -s "$BUILD/windows-$ARCH/ProjectOutlands.exe"
  test -s "$BUILD/windows-$ARCH/ProjectOutlands.pck"
  PACKAGE="ProjectOutlands-Windows-$ARCH"
  mkdir -p "$DIST/$PACKAGE"
  cp -a "$BUILD/windows-$ARCH/." "$DIST/$PACKAGE/"
  cat > "$DIST/$PACKAGE/README-INSTALL.txt" <<EOF
PROJECT OUTLANDS - WINDOWS PORTABLE BUILD

Extract the entire ZIP to a folder, then launch ProjectOutlands.exe.
Keep the PCK and any DLL files in the same folder as the EXE.
Windows $ARCH build. This is an unsigned test build, not an installer.
EOF
  (cd "$DIST" && zip -qr "$PACKAGE.zip" "$PACKAGE")
done

# Android templates and SDK are required for Android exports.
for TEMPLATE in "$ANDROID/android_debug.apk" "$ANDROID/android_release.apk"; do
  [[ -s "$TEMPLATE" ]] || {
    echo "Missing $TEMPLATE. Run scripts/build_android_templates.sh first." >&2
    exit 2
  }
done
: "${ANDROID_SDK_ROOT:=${ANDROID_HOME:-}}"
[[ -n "$ANDROID_SDK_ROOT" ]] || {
  echo "Set ANDROID_SDK_ROOT before exporting Android APKs." >&2
  exit 2
}
mkdir -p "$BUILD"
if [[ ! -s "$BUILD/debug.keystore" ]]; then
  keytool -genkeypair -noprompt -keystore "$BUILD/debug.keystore" \
    -storepass android -alias androiddebugkey -keypass android \
    -keyalg RSA -keysize 2048 -validity 9999 \
    -dname "CN=Project Outlands Debug,O=Project Outlands,C=US"
fi

mkdir -p "$HOME/.config/godot"
SETTINGS="$HOME/.config/godot/editor_settings-3.tres"
touch "$SETTINGS"
cat >> "$SETTINGS" <<EOF
export/android/android_sdk_path = "$ANDROID_SDK_ROOT"
export/android/debug_keystore = "$BUILD/debug.keystore"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
EOF

for PRESET in \
  "Android ARMv7 32-bit" \
  "Android ARM64 64-bit" \
  "Android x86 32-bit" \
  "Android x86_64 64-bit" \
  "Android Universal (ARM and Intel)"; do
  "$GODOT_BIN" --path "$ROOT" --export-debug "$PRESET"
done

python3 "$ROOT/scripts/package_android_xapk.py" \
  --apk "$ANDROID/ProjectOutlands-Universal.apk" \
  --output "$ANDROID/ProjectOutlands-Universal.xapk"

echo "Exported portable builds:"
find "$BUILD/windows-x86" "$BUILD/windows-x86_64" "$ANDROID" "$DIST" -maxdepth 2 -type f -printf '%p (%s bytes)\n' | sort
