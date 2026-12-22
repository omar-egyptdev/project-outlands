#!/usr/bin/env bash
set -euo pipefail

GODOT="${GODOT_BIN:-godot}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT}"

"${GODOT}" --version | grep -q "^3.6.3"
mkdir -p build/windows-x86 build/windows-x86_64 build/android

"${GODOT}" --path . --export "Windows x86" "build/windows-x86/ProjectOutlands.exe"
"${GODOT}" --path . --export "Windows x86_64" "build/windows-x86_64/ProjectOutlands.exe"

if [[ -f build/android/android_release.apk && -f build/android/android_debug.apk ]]; then
  "${GODOT}" --path . --export "Android ARMv7 32-bit" "build/android/ProjectOutlands-ARMv7.apk"
  "${GODOT}" --path . --export "Android ARM64 64-bit" "build/android/ProjectOutlands-ARM64.apk"
  "${GODOT}" --path . --export "Android Universal (ARM and Intel)" "build/android/ProjectOutlands-Universal.apk"
else
  echo "Android templates missing. Run scripts/build_android_templates.sh first." >&2
  exit 3
fi

echo "Windows and Android export files were written under build/."
