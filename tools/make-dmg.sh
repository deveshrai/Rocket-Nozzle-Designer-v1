#!/bin/sh
# A disk image with the Mac app, for Apple Silicon and Intel:
#   tools/make-dmg.sh <Qt's folder, like ~/Qt/6.12.0/macos> [output folder]
# Needs CMake and Ninja on the PATH, and Xcode. Signed ad hoc, unless SIGN_IDENTITY names a
# Developer ID certificate.
set -e
qt=$1
cd "$(dirname "$0")/.."
out=${2:-dist}
version=$(sed -n 's/^project(.* VERSION \([0-9.]*\).*/\1/p' CMakeLists.txt)
build=$(mktemp -d)
cmake -S . -B "$build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH="$qt" \
    -DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" -DBUILD_TESTING=OFF
cmake --build "$build" --target RocketNozzleDesigner
app="$build/Rocket Nozzle Designer.app"
"$qt/bin/macdeployqt" "$app" -qmldir=qml -verbose=0 2>/dev/null
rm -rf "$app/Contents/PlugIns/sqldrivers" # databases: not used here
strip -x "$app/Contents/MacOS/Rocket Nozzle Designer"
for p in $(otool -l "$app/Contents/MacOS/Rocket Nozzle Designer" | awk '/LC_RPATH/ {r = 1} r && $1 == "path" {print $2; r = 0}' | grep '^/' | sort -u); do
    install_name_tool -delete_rpath "$p" "$app/Contents/MacOS/Rocket Nozzle Designer" 2>/dev/null
done
mkdir -p "$app/Contents/Resources/licenses" "$out"
cp LICENSE LICENSE-APACHE THIRD-PARTY.md licenses/*.txt "$app/Contents/Resources/licenses/"
codesign --force --deep --sign "${SIGN_IDENTITY:--}" ${SIGN_IDENTITY:+--options runtime --timestamp} "$app"
codesign --verify --deep --strict "$app"
stage="$build/dmg"
mkdir "$stage"
cp -R "$app" "$stage/"
ln -s /Applications "$stage/Applications"
dmg="$out/Rocket-Nozzle-Designer-$version-macOS.dmg"
hdiutil create -quiet -volname "Rocket Nozzle Designer" -srcfolder "$stage" -ov -format UDZO "$dmg"
echo "$dmg"
