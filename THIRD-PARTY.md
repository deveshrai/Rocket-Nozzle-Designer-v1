# What the downloads contain besides this app

The app's own code is MIT or Apache-2.0, as you like (`LICENSE`, `LICENSE-APACHE`).

**Qt 6.12** (Core, Gui, Qml, Quick, Quick Controls, Quick Dialogs, Svg and the modules they
need), © The Qt Company Ltd. and contributors, used under the GNU Lesser General Public
License version 3 (`licenses/LGPL-3.0.txt`, which adds to `licenses/GPL-3.0.txt`). Qt is in
the downloads as separate shared libraries, which you may replace with your own build.

- **Mac**: The Qt Company's own build, unchanged. Source:
  <https://download.qt.io/official_releases/qt/6.12/6.12.0/>
- **Android**: built from the same source with the patches and scripts in
  <https://github.com/deveshrai/qt-android-fullport> (`patches/`,
  `scripts/build-qt-android.sh`).

Qt itself contains other open-source parts (FreeType, HarfBuzz, PCRE2, libpng, zlib and more),
listed with their licenses at <https://doc.qt.io/qt-6/licenses-used-in-qt.html>.

**The Android package** also has LLVM's C++ library (libc++), Apache-2.0 with the LLVM
exceptions, and AndroidX libraries, Apache-2.0 (`LICENSE-APACHE`).
