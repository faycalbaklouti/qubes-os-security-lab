#!/bin/sh
# Lane QUBSD-14: packages, base.txz, and two xephyr-xclip builds on the FreeBSD 14.5 VM
set -ex
cd /root
env ASSUME_ALWAYS_YES=yes pkg bootstrap -f >/dev/null
pkg install -y xorg-vfbserver xephyr xclip xdotool bspwm xprop xwininfo libXi libXfixes libX11 >/dev/null
[ -f base.txz ] || fetch -q https://download.freebsd.org/releases/amd64/14.5-RELEASE/base.txz
[ -f MANIFEST ] || fetch -q https://download.freebsd.org/releases/amd64/14.5-RELEASE/MANIFEST
for t in main fix; do
  cc -DDEBUG -Wall -Wextra -Werror -std=c11 -g -I/usr/local/include src/$t/c_code/xephyr-xclip.c \
     -L/usr/local/lib -lX11 -lXi -lXfixes -o /root/xephyr-xclip.$t
done
ls -l /root/xephyr-xclip.*
