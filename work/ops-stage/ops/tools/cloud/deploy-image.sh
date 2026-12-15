#!/bin/bash
set -euo pipefail
R=/srv/qubes-lab/runs/perf2-bm-20261210/install
IMG=$R/vm/qubes-bm.raw
KEY=$R/secrets/perf2bm-push
HOST=root@<host-ip>
TARGET=/dev/disk/by-id/nvme-SAMSUNG_MZVL2512HCJQ-00B07_S63CNX0W107202
LOG=$R/logs/deploy-$(date -u +%Y%m%dT%H%M%SZ).log
SSH=(ssh -i "$KEY" -o IdentitiesOnly=yes -o BatchMode=yes -o UserKnownHostsFile="$R/secrets/known_hosts.rescue" -o StrictHostKeyChecking=accept-new "$HOST")
exec > >(tee -a "$LOG") 2>&1
SIZE=$(stat -c %s "$IMG")
echo "image $IMG size $SIZE"
! pgrep -f "perf2bm-(install|firstboot|biostest)" >/dev/null || { echo "REFUSED: an install VM still uses the image"; exit 1; }
"${SSH[@]}" "set -e; dev=\$(readlink -f $TARGET); echo target \$dev; [ \"\$(blockdev --getsize64 \$dev)\" -ge $SIZE ]; ! lsblk -n -o MOUNTPOINT \$dev | grep -q .; ! grep -q \"\${dev#/dev/}\" /proc/mdstat; echo TARGET_OK"
( sha256sum "$IMG" | cut -d' ' -f1 > "$R/logs/image.sha256" ) &
hashpid=$!
t0=$(date +%s)
zstd -T4 -3 -q -c "$IMG" | "${SSH[@]}" "zstd -d -q -c | dd of=$TARGET bs=16M iflag=fullblock oflag=direct status=none && sync && echo WRITE_OK"
echo "stream took $(( $(date +%s) - t0 )) s"
wait "$hashpid"
want=$(cat "$R/logs/image.sha256")
got=$("${SSH[@]}" "head -c $SIZE $TARGET | sha256sum | cut -d' ' -f1")
echo "image sha256 $want"
echo "disk  sha256 $got"
[ "$want" = "$got" ] || { echo "VERIFY_FAILED"; exit 1; }
"${SSH[@]}" "set -e; dev=\$(readlink -f $TARGET); sfdisk --relocate gpt-bak-std \$dev; echo ', +' | sfdisk --no-reread -N 4 \$dev; partprobe \$dev || true; sleep 2; lsblk -o NAME,SIZE,TYPE,FSTYPE,PARTTYPENAME \$dev"
echo DEPLOY_DONE
