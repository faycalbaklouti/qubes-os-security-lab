#!/bin/bash
ps -eo pid,args | grep "[q]emu-system.*e2e-exp-u68" | cut -c1-80
ps -eo pid,args | grep "[w]hile pgrep" | cut -c1-80
bash /srv/e2e/EXP-U68/run-arm.sh ept-qbuild-4.19.6-9-debug kvm host xen-qbuild-4.19.6-9-debug initramfs-4.19.6-9.cpio.gz 900
grep -a -E "U68-RUN (arm|end)|Xen version|gfn 0x|max_gpfn after|Test result|Assertion" /srv/e2e/EXP-U68/logs/ept-qbuild-4.19.6-9-debug.serial.log | cut -c1-140
