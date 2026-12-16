#!/bin/bash
# runs inside the container
set -u
echo "== versions"; grep -E '^(qubes-|xen-|xorg-x11-server|libX11|libxcb|clang|compiler-rt|glibc-2|libnotify|libpng|libconfig)' /opt/shipped/rpm-qa.txt
echo "== shipped files"; find /opt/shipped/usr /opt/shipped/etc -type f | head -40
echo "== headers"; ls -la /usr/include/xen/gntdev.h /usr/include/xen/grant_table.h /usr/include/libvchan.h /usr/include/qubes/pure.h /usr/include/qubes-gui-protocol.h /usr/include/qubesdb-client.h 2>&1
pkg-config --cflags --libs x11 x11-xcb xcb xcb-shm xcb-aux glib-2.0 vchan libpng libnotify libconfig 2>&1 | head -3
echo "== gntdev node"; ls -la /dev/xen/ ; stat -c '%F %t:%T' /dev/xen/gntdev
echo "== cpus allowed"; grep Cpus_allowed_list /proc/self/status; id; ls -ld /run/qubes /var/run
echo "== build stubxen"; gcc -O1 -shared -fPIC -o /tmp/stubxen.so /work/stubxen.c && echo ok
echo "== Xvfb with shipped shmoverride"
mkdir -p /run/qubes
LD_PRELOAD="/tmp/stubxen.so /opt/shipped/usr/lib64/qubes-gui-daemon/shmoverride.so" Xvfb :1 -screen 0 1920x1080x24 -nolisten tcp -noreset > /tmp/xvfb.log 2>&1 &
XP=$!
for i in $(seq 1 50); do [ -S /tmp/.X11-unix/X1 ] && break; sleep 0.1; done
sleep 0.3
cat /tmp/xvfb.log
ls -la /run/qubes/
DISPLAY=:1 xdpyinfo | grep -E 'version|vendor|dimensions|MIT-SHM|XTEST|Composite|DAMAGE|XFIXES' 
kill $XP; wait $XP 2>/dev/null
echo "== symbols referenced by shipped shmoverride"; nm -D --undefined-only /opt/shipped/usr/lib64/qubes-gui-daemon/shmoverride.so | grep -E 'xc_|xengnttab|stat|mmap'
sha256sum /opt/shipped/usr/lib64/qubes-gui-daemon/shmoverride.so /opt/shipped/usr/bin/qubes-guid
