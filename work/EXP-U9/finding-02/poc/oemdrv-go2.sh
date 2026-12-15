#!/bin/bash
cd /srv/qubes-lab/runs/EXP-U9 || exit 1
X=/srv/qubes-lab/runs/EXP-U9/iso/x
TAG=patched-with INITRD=$X/initrd-patched.img bash oemdrv.sh with 2>&1 | tail -2
TAG=patched-explicit INITRD=$X/initrd-patched.img EXTRA="inst.ks=hd:LABEL=OEMDRV:/ks.cfg" bash oemdrv.sh with 2>&1 | tail -2
