#!/usr/bin/env bash
set -euo pipefail

# Godot 3.6.3 Android template builder for ARMv7, ARM64, x86 and x86_64.
# Official 3.6 procedure: build both release targets for each ABI, then package
# the native libraries into android_release.apk and android_debug.apk.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$ROOT/build"
SOURCE_DIR="${GODOT_SOURCE_DIR:-$BUILD_DIR/godot-3.6.3-source}"
VENV_DIR="$BUILD_DIR/scons-venv"
GODOT_TAG="3.6.3-stable"
NDK_VERSION="23.2.8568313"
JOBS="${GODOT_BUILD_JOBS:-2}"

: "${ANDROID_SDK_ROOT:=${ANDROID_HOME:-$HOME/Android/Sdk}}"
: "${ANDROID_NDK_ROOT:=$ANDROID_SDK_ROOT/ndk/$NDK_VERSION}"
export ANDROID_SDK_ROOT
export ANDROID_HOME="$ANDROID_SDK_ROOT"
export ANDROID_NDK_ROOT
export ANDROID_NDK_HOME="$ANDROID_NDK_ROOT"

if [[ ! -d "$ANDROID_SDK_ROOT" ]]; then
  echo "Android SDK not found at: $ANDROID_SDK_ROOT" >&2
  exit 2
fi
if [[ ! -d "$ANDROID_NDK_ROOT" ]]; then
  echo "Android NDK $NDK_VERSION not found at: $ANDROID_NDK_ROOT" >&2
  exit 2
fi
command -v python3 >/dev/null 2>&1 || { echo "Python 3 is required." >&2; exit 2; }
command -v git >/dev/null 2>&1 || { echo "Git is required." >&2; exit 2; }

mkdir -p "$BUILD_DIR"
python3 -m venv "$VENV_DIR"
"$VENV_DIR/bin/python" -m pip install --upgrade pip
"$VENV_DIR/bin/python" -m pip install "scons>=3.0,<5"
export PATH="$VENV_DIR/bin:$PATH"

if [[ ! -d "$SOURCE_DIR/.git" ]]; then
  rm -rf "$SOURCE_DIR"
  git clone --depth 1 --branch "$GODOT_TAG" https://github.com/godotengine/godot.git "$SOURCE_DIR"
  git -C "$SOURCE_DIR" submodule update --init --recursive
fi

cd "$SOURCE_DIR"
for TARGET in release release_debug; do
  for ARCH in armv7 arm64v8 x86 x86_64; do
    echo "Building Godot Android template: target=$TARGET arch=$ARCH"
    scons platform=android target="$TARGET" android_arch="$ARCH" -j"$JOBS"
  done

  echo "Packaging the $TARGET Android template with Gradle"
  cd "$SOURCE_DIR/platform/android/java"
  chmod +x ./gradlew
  ./gradlew --no-daemon generateGodotTemplates
  cd "$SOURCE_DIR"
done

mkdir -p "$BUILD_DIR/android"
DEBUG_TEMPLATE="$SOURCE_DIR/bin/android_debug.apk"
RELEASE_TEMPLATE="$SOURCE_DIR/bin/android_release.apk"
[[ -s "$DEBUG_TEMPLATE" ]] || { echo "Missing $DEBUG_TEMPLATE" >&2; exit 1; }
[[ -s "$RELEASE_TEMPLATE" ]] || { echo "Missing $RELEASE_TEMPLATE" >&2; exit 1; }

for ABI in armeabi-v7a arm64-v8a x86 x86_64; do
  for TEMPLATE in "$DEBUG_TEMPLATE" "$RELEASE_TEMPLATE"; do
    if ! unzip -Z1 "$TEMPLATE" | grep -E "(^|/)$ABI/libgodot_android\\.so$" >/dev/null; then
      echo "Template $TEMPLATE does not contain libgodot_android.so for $ABI." >&2
      exit 1
    fi
  done
done

cp "$DEBUG_TEMPLATE" "$BUILD_DIR/android/android_debug.apk"
cp "$RELEASE_TEMPLATE" "$BUILD_DIR/android/android_release.apk"
echo "Godot 3.6.3 Android templates are ready for all four ABIs."
