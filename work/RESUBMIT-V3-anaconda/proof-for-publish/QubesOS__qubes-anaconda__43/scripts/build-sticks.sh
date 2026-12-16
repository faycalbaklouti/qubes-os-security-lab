#!/bin/bash
# Builds the three test drives (32 MB FAT images) from trees/ and the marker package:
#   stick-oemdrv.img   label OEMDRV:    /ks.cfg, /rhdd3, /rpms/x86_64/dd-marker-1.0-1.x86_64.rpm
#   stick-notoem.img   label NOTOEM:    the same files
#   stick-qubesoem.img label QUBES_OEM: /ks.cfg (trees/qubesoem)
# dd-marker-1.0-1.x86_64.rpm comes from "rpmbuild -bb dd-marker.spec" on Fedora 41 and is not signed.
set -eu
cd "$(dirname "$0")"
for pair in oemdrv:OEMDRV notoem:NOTOEM qubesoem:QUBES_OEM; do
    name=${pair%%:*}; label=${pair##*:}
    tree=trees/$name; [ "$name" = notoem ] && tree=trees/oemdrv
    rm -f media/stick-$name.img
    truncate -s 32M media/stick-$name.img
    mkfs.vfat -n "$label" media/stick-$name.img > /dev/null
    mcopy -s -i media/stick-$name.img "$tree"/* ::
done
