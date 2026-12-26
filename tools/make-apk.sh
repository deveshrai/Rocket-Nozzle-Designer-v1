#!/bin/sh
# The Android package (arm64), signed:
#   tools/make-apk.sh <Qt for Android> <Qt for this computer> <keystore> <file with its password> [output folder]
# Needs CMake and Ninja on the PATH, JAVA_HOME, ANDROID_SDK_ROOT and ANDROID_NDK_ROOT.
set -e
qt=$1 host=$2 key=$3 pass=$4
cd "$(dirname "$0")/.."
out=${5:-dist}
version=$(sed -n 's/^project(.* VERSION \([0-9.]*\).*/\1/p' CMakeLists.txt)
build=$(mktemp -d)
cmake -S . -B "$build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_TOOLCHAIN_FILE="$qt/lib/cmake/Qt6/qt.toolchain.cmake" -DQT_HOST_PATH="$host" \
    -DANDROID_SDK_ROOT="$ANDROID_SDK_ROOT" -DANDROID_NDK_ROOT="$ANDROID_NDK_ROOT"
cmake --build "$build" --target apk
unsigned=$(find "$build" -name '*release-unsigned.apk' | head -1)
tools=$(ls -d "$ANDROID_SDK_ROOT"/build-tools/* | sort -V | tail -1)
mkdir -p "$out"
apk="$out/Rocket-Nozzle-Designer-$version-android-arm64.apk"
"$tools/zipalign" -f -P 16 4 "$unsigned" "$build/aligned.apk"
"$tools/apksigner" sign --ks "$key" --ks-pass "file:$pass" --out "$apk" "$build/aligned.apk"
rm -f "$apk.idsig"
"$tools/apksigner" verify --print-certs "$apk"
echo "$apk"
