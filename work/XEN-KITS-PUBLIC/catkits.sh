#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
for k in EXP-U19-ver-01-ioreq-alloc-pages-rfc EXP-U19-ver-02-stime2tsc-saturate-rfc EXP-U29-xen-libxl-disk-eject XKe2e2-xen-01-vpic-poll-lock XKe2e2-xen-02-vcpu-time-remote-update XKe2e2-xen-03-gnttab-eperm XKe2e2-xen-xen-hvm-mtrr-save XKe2e2-xen-xen-hypfs-path-buffer XKe2e2-xen-xen-libxl-qmp-early-reply XKe2e2-xen-xen-vchan-socket-proxy-eagain; do
  echo "@@@@ITEM $k"
  cat $R/JUDGE-QUEUE/items/$k.json
  echo
  echo "@@@@HELD $k"
  cat $R/JUDGE-QUEUE/held/$k.md
  echo
done
echo "@@@@VTD-item"; cat $R/JUDGE-QUEUE/items/XKe2e2-xen-xen-vtd-fault-regs-rmrr.json; echo; echo "@@@@VTD-held"; cat $R/JUDGE-QUEUE/held/XKe2e2-xen-xen-vtd-fault-regs-rmrr.md
