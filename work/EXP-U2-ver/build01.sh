#!/bin/bash
set -e
L=/srv/qubes-lab/runs/completion-20261212/EXP-U2-ver
cd $L/build/qubes-app-linux-usb-proxy
git checkout -q -B u2v-r43 v4.3.6; python3 $L/mkpatch01.py; git commit -qam "q-dev: treat malformed USB interfaces from QubesDB as unknown"; git diff v4.3.6 > $L/patches/qubes-app-linux-usb-proxy-v4.3.6.patch
git checkout -q -B u2v-main origin/main; python3 $L/mkpatch01.py tests; git commit -qam "q-dev: treat malformed USB interfaces from QubesDB as unknown"; git diff origin/main > $L/patches/qubes-app-linux-usb-proxy-main.patch
cat $L/patches/qubes-app-linux-usb-proxy-main.patch
grep -n "usb_device_with_desc\|^import\|^from\|device_protocol" qubesusbproxy/tests.py | head -30
