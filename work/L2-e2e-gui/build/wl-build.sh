#!/bin/bash
# build qubes-gui-agent-wayland (for-review) with meson + bundled wlroots 0.16 subproject, inside l2e-f44; usage: wl-build.sh <ref> <tag>
set -euo pipefail
ref=$1 tag=$2
git config --global --add safe.directory '*'
dnf -y -q install meson ninja-build cargo rustc wayland-devel wayland-protocols-devel libdrm-devel libxkbcommon-devel pixman-devel pam-devel systemd-devel \
  libxcb-devel xcb-util-wm-devel xcb-util-renderutil-devel libinput-devel libseat-devel mesa-libgbm-devel mesa-libEGL-devel mesa-libGLES-devel libdisplay-info-devel hwdata-devel \
  xorg-x11-server-Xwayland-devel xcb-util-errors-devel glslang vulkan-loader-devel libudev-devel git >/dev/null 2>&1 || true
[ -n "${PRE:-}" ] && dnf install -y -q $PRE >/dev/null 2>&1
d=/w/wl/$tag; rm -rf $d; mkdir -p $d; cd $d
git clone -q /w/src/qubes-gui-agent-wayland src; cd src; git checkout -q $ref
git -c protocol.file.allow=always submodule update --init --recursive -q 2>&1 | tail -2
mkdir -p subprojects; [ -e subprojects/wlroots ] || ln -s ../wlroots-subproject subprojects/wlroots
meson setup build -Dwerror=false -Dwlroots:examples=false -Dwlroots:backends=libinput -Dwlroots:renderers=gles2 --prefix=/usr > /w/logs/wl-$tag-setup.log 2>&1 || { tail -30 /w/logs/wl-$tag-setup.log; exit 1; }
meson compile -C build > /w/logs/wl-$tag-build.log 2>&1 || { tail -40 /w/logs/wl-$tag-build.log; exit 1; }
find build -maxdepth 3 -type f -perm -u+x -name 'qubes-compositor*' -o -maxdepth 4 -name 'libwlroots*.so*' | head
echo "BUILT $tag $(git rev-parse HEAD)"
