#!/bin/bash
# Builds the lab disk images from media-src/ (no root needed):
#   media/ks-install.img  FAT, label QUBES_OEM, /ks.cfg = ks-install.cfg  (found by the OEM boot entry's arguments)
#   media/ks-inspect.img  FAT, label QUBES_OEM, /ks.cfg = ks-inspect.cfg  (second boot)
#   media/labdata.img     ext4, label LABDATA: inspect.sh, ks-install.cfg, the sample packages, out/
set -eu
E=$(cd "$(dirname "$0")" && pwd)
cd "$E"
for k in install inspect; do
    rm -f media/ks-$k.img
    truncate -s 16M media/ks-$k.img
    mkfs.vfat -n QUBES_OEM media/ks-$k.img > /dev/null
    mcopy -i media/ks-$k.img media-src/ks-$k.cfg ::ks.cfg
done
rm -rf stage && mkdir -p stage/out stage/samples
cp media-src/inspect.sh media-src/ks-install.cfg stage/
cp media-src/samples/*.rpm stage/samples/
rm -f media/labdata.img
mke2fs -q -t ext4 -L LABDATA -d stage media/labdata.img 160M
rm -rf stage
sha256sum media/ks-install.img media/ks-inspect.img media/labdata.img media-src/ks-install.cfg media-src/ks-inspect.cfg media-src/inspect.sh
