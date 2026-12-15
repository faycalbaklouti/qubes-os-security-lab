#!/bin/bash
# Reduce <variant>/build to what external module builds need (plus vmlinux and System.map).
set -euo pipefail
B=/srv/qubes-lab/runs/completion-20261212/GX-kernels/$1/build
cd $B
rm -f vmlinux.o vmlinux.unstripped vmlinux.a .tmp_vmlinux* 
find . \( -path ./scripts -o -path ./tools -o -path ./include -o -path ./arch/x86/include \) -prune -o \
  -type f \( -name '*.o' -o -name '*.ko' -o -name '*.a' -o -name '*.mod' -o -name '*.mod.c' \
  -o -name '.*.cmd' -o -name '*.o.d' -o -name '*.lst' -o -name '*.dwo' -o -name 'modules.order' \) -print0 | xargs -0 rm -f
find scripts tools -type f \( -name '*.o' -o -name '*.a' \) -delete
rm -rf usr/include .tmp_*
find . -type d -empty -delete
du -sh .
