#!/usr/bin/env bash
set -euo pipefail

if ! command -v clang >/dev/null 2>&1; then
  echo "[MacShade] Error: clang not found. Install Xcode Command Line Tools: xcode-select --install" >&2
  exit 1
fi

ARCH="${MACSHADE_ARCH:-arm64}"
MIN_OS="${MACSHADE_MIN_OS:-15.0}"

mkdir -p build

echo "[MacShade] Building libmacshade_metal.dylib for Apple M1 ${ARCH} (macOS ${MIN_OS}+, -O3 -flto -mcpu=apple-m1)..."
clang -shared -fPIC -O3 -flto -mcpu=apple-m1 \
  -arch "${ARCH}" \
  -mmacosx-version-min="${MIN_OS}" \
  -Wall -Wextra \
  -fobjc-arc \
  -fomit-frame-pointer \
  -framework Foundation \
  -framework Metal \
  -framework MetalFX \
  -framework QuartzCore \
  macshade_metal.m \
  -o build/libmacshade_metal.dylib

echo "[MacShade] Built optimized native/build/libmacshade_metal.dylib"
file build/libmacshade_metal.dylib || true
ls -lh build/libmacshade_metal.dylib
