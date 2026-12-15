#!/bin/sh
# EXP-U36: create the lab overlay on aws3; its backing file is the read-only base on aws4, read over NBD.
set -eu
L=u36
mkdir -p /srv/e2e/$L/vm
[ -f /srv/e2e/$L/vm/$L.qcow2 ] && { echo "overlay exists"; exit 0; }
qemu-img info nbd://<private-ip>:10836 | head -5
qemu-img create -q -f qcow2 -b nbd://<private-ip>:10836 -F raw /srv/e2e/$L/vm/$L.qcow2
qemu-img info /srv/e2e/$L/vm/$L.qcow2 | head -12
qemu-io -r -c 'read -v 0 512' --image-opts driver=qcow2,file.driver=file,file.filename=/srv/e2e/$L/vm/$L.qcow2,backing.file.reconnect-delay=900 | head -4
