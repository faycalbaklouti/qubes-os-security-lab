#!/bin/bash
cd /work/build
PK="x11 x11-xcb xcb xcb-shm xcb-aux glib-2.0 gobject-2.0 vchan libpng libnotify libconfig"
clang -g -O1 -D_GNU_SOURCE -I/usr/include -Isrc-4.3.20/include -Isrc-4.3.20/gui-daemon -I/work/harness $(pkg-config --cflags $PK) -include /work/harness/u22_redirect.h -c src-4.3.20/gui-daemon/trayicon.c -o /tmp/t.o 2>&1 | head -30
