#!/bin/bash
# usage: build-stage2-iso.sh <respun install.img> <out.iso>
# Wraps a stage-2 image in an ISO 9660 volume labeled STAGE2, at /images/install.img, which is where
# inst.stage2=hd:LABEL=STAGE2 looks for it.
set -eu
t=$(mktemp -d)
mkdir "$t/images"
cp "$1" "$t/images/install.img"
xorriso -as mkisofs -R -V STAGE2 -o "$2" "$t" 2> /dev/null
rm -rf "$t"
sha256sum "$2"
