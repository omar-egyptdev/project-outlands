#!/usr/bin/env bash
set -euo pipefail

# Builds Godot 3.6.3 Android export templates containing ARMv7, ARM64, x86 and x86_64.
# Requires JDK 17, Android SDK, NDK r23c (23.2.8568313), Python 3 and SCons.
# Run from the repository root or invoke this script by absolute/relative path.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="3.6.3-stable"
SOURCE="${ROOT}/build/godot-${VERSION}-source"
ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
ANDROID_NDK_ROOT="${ANDROID_NDK_ROOT:-${ANDROID_SDK_ROOT}/ndk/23.2.8568313}"

if [[ -z "${ANDROID_SDK_ROOT}" || ! -d "${ANDROID_SDK_ROOT}" ]]; then
  echo "Set ANDROID_SDK_ROOT to your installed Android SDK." >&2
  exit 2
fi
if [[ ! -d "${ANDROID_NDK_ROOT}" ]]; then
  echo "NDK r23c was not found at ${ANDROID_NDK_ROOT}" >&2
  echo "Install NDK 23.2.8568313 with Android SDK Manager." >&2
  exit 2
fi

export ANDROID_HOME="${ANDROID_SDK_ROOT}"
export ANDROID_SDK_ROOT
export ANDROID_NDK_ROOT
export ANDROID_NDK_HOME="${ANDROID_NDK_ROOT}"

mkdir -p "${ROOT}/build"
if [[ ! -d "${SOURCE}/.git" ]]; then
  git clone --depth 1 --branch "${VERSION}" https://github.com/godotengine/godot.git "${SOURCE}"
fi

python3 -m pip install --user scons
export PATH="${HOME}/.local/bin:${PATH}"

pushd "${SOURCE}" >/dev/null
for TARGET in release release_debug; do
  for ARCH in armv7 arm64v8 x86 x86_64; do
    echo "Building Godot ${VERSION}: ${TARGET}, ${ARCH}"
    scons platform=android target="${TARGET}" android_arch="${ARCH}"
  done

  pushd platform/android/java >/dev/null
  ./gradlew --no-daemon generateGodotTemplates
  popd >/dev/null

  mkdir -p "${ROOT}/build/android"
  if [[ "${TARGET}" == "release" ]]; then
    cp bin/android_release.apk "${ROOT}/build/android/android_release.apk"
  else
    cp bin/android_debug.apk "${ROOT}/build/android/android_debug.apk"
  fi
done
popd >/dev/null

echo "Android export templates are in build/android/."
echo "Use the ARMv7, ARM64 or Universal Android presets in export_presets.cfg."
