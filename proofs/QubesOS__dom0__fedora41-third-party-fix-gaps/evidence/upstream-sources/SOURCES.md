# Where these files come from

| File | Source |
|---|---|
| qtbase-6.8.3-* | https://raw.githubusercontent.com/qt/qtbase/v6.8.3/src/gui/... (and the earlier run's copies of qtextdocument.cpp, qtextimagehandler.cpp at v6.8.3) |
| qtwebengine-6.8.3-* | https://raw.githubusercontent.com/qt/qtwebengine/v6.8.3/... |
| qt683-pdfium-* | https://code.qt.io/cgit/qt/qtwebengine-chromium.git/plain/<path>?id=55749ed0af5869215b88007df0cba430746583ae, the src/3rdparty submodule commit of qtwebengine tag v6.8.3 |
| pdfium fix commits | https://pdfium.googlesource.com/pdfium, listed in ../../cve/pdfium-fix-commits.txt (Chromium bug IDs from NVD references) |
| fedora41-qt6-qtwebengine-spec-excerpt.txt | https://src.fedoraproject.org/rpms/qt6-qtwebengine/raw/f41/f/qt6-qtwebengine.spec |
| pango-*.diff | GNOME GitLab pango commits 8aa2f8e9 (#902, CVE-2026-147323, pango/pango-item.c) and 25f693e3 (#901, CVE-2026-147322, pango/break.c) between 1.58.2 and 1.58.3 |
| libinput-1.27.1-udev-libinput-device-group.c | https://gitlab.freedesktop.org/libinput/libinput/-/raw/1.27.1/udev/libinput-device-group.c |
