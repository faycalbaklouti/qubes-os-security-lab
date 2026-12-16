#!/bin/bash
# qvm-copy check on the final-tree templates; pass 2's copy step hit a file left in
# the peer's QubesIncoming by pass 1, so the peer's incoming dir is cleared first.
set -u
L=/root/e2e/RV3V49/logs
exec > >(tee "$L/copy-check.log") 2>&1
echo "== copy-check start $(date -u +%FT%TZ)"
K=6.18.64-1.fc41
qvm-check -q --running rv3v49-peer || qvm-start -q rv3v49-peer
exec 3<<EOF
c1 rv3v49-tpr $K-rv3-r
c2 rv3v49-tprrfc $K-rv3ioctl-r
c3 rv3v49-tprrfc $K
c4 rv3v49-trev $K
EOF
while read -r -u 3 tag tpl kern; do
  v="rv3v49-$tag"
  qvm-create -q -C AppVM -t "$tpl" -l red --prop netvm= --prop kernel="$kern" --prop memory=500 --prop maxmem=900 "$v"
  qvm-tags "$v" add rv3v49
  qvm-start -q "$v" || { echo "$v: start failed"; qvm-remove -f "$v"; continue; }
  qvm-run -q --pass-io rv3v49-peer 'rm -rf /home/user/QubesIncoming'
  src=$(qvm-run -q --pass-io "$v" 'head -c 4000000 /dev/urandom > /tmp/c.bin && sha256sum /tmp/c.bin | cut -c1-16 && timeout 60 qvm-copy-to-vm rv3v49-peer /tmp/c.bin >/dev/null 2>&1; echo rc=$?' | tr '\n' ' ')
  dst=$(qvm-run -q --pass-io rv3v49-peer "sha256sum /home/user/QubesIncoming/$v/c.bin | cut -c1-16")
  echo "$v template=$tpl kernel=$kern src+rc: $src dst: $dst"
  qvm-shutdown --wait --timeout 90 "$v"; qvm-remove -f "$v"
done
qvm-shutdown --wait --timeout 90 rv3v49-peer
echo "== copy-check done $(date -u +%FT%TZ)"
