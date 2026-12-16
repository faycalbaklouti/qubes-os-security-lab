#!/bin/bash
# build qubes-compositor for three refs in one Fedora 44 container; werror=false because the base already fails -Werror with GCC 16 (calloc-transposed-args in qubes_allocator.c, qubes_backend.c)
set -uo pipefail
printf '[qubes-vm]\nname=qubes vm\nbaseurl=https://yum.qubes-os.org/r4.3/current/vm/fc44\ngpgcheck=0\nenabled=1\n' > /etc/yum.repos.d/qubes.repo
dnf -y -q install meson ninja-build cargo rustc gcc wayland-devel wayland-protocols-devel libdrm-devel libxkbcommon-devel pixman-devel pam-devel systemd-devel \
  libxcb-devel xcb-util-wm-devel xcb-util-renderutil-devel libinput-devel libseat-devel mesa-libgbm-devel mesa-libEGL-devel mesa-libGLES-devel libdisplay-info-devel hwdata-devel \
  xorg-x11-server-Xwayland-devel xcb-util-errors-devel glslang vulkan-loader-devel libudev-devel git qubes-db-devel qubes-gui-common-devel qubes-libvchan-xen-devel xen-devel --skip-unavailable > /out/dnf.log 2>&1 || { tail -20 /out/dnf.log; exit 1; }
rpm -q gcc meson wayland-devel qubes-db-devel qubes-gui-common-devel | tee /out/toolchain.txt
git config --global --add safe.directory '*'
rm -rf /b; git clone -q /src /b/src; cd /b/src
git -c protocol.file.allow=always submodule update --init --recursive -q 2>&1 | tail -2
mkdir -p subprojects; [ -e subprojects/wlroots ] || ln -s ../wlroots-subproject subprojects/wlroots
for pair in "base origin/for-review" "fix fix/wayland-clipboard-size-on-eagain" "revert revert-arm"; do
  set -- $pair; tag=$1; ref=$2
  git checkout -q $ref; echo "== $tag $(git rev-parse HEAD) tree $(git rev-parse HEAD^{tree})"
  if [ ! -d build ]; then
    meson setup build -Dwlroots:examples=false -Dwlroots:backends=libinput -Dwlroots:renderers=gles2 -Dwerror=false --prefix=/usr > /out/setup.log 2>&1 || { tail -30 /out/setup.log; exit 1; }
  fi
  touch cbits/qubes_clipboard.c
  meson compile -C build > /out/build-$tag.log 2>&1 || { echo "   build FAILED"; tail -30 /out/build-$tag.log; exit 1; }
  echo "   build OK; compiler warnings in cbits/qubes_clipboard.c: $(grep -c 'qubes_clipboard.c.*warning' /out/build-$tag.log)"
  mkdir -p /out/wlbin/wl$tag; cp build/qubes-compositor /out/wlbin/wl$tag/; cp -L $(find build -name 'libwlroots.so.*' | head -1) /out/wlbin/wl$tag/ 2>/dev/null
  sha256sum /out/wlbin/wl$tag/* | sed 's/^/   /'
done
