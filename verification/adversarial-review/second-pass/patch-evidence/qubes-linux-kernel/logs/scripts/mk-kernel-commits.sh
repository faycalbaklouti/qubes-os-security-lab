#!/bin/bash
set -euo pipefail
S=/srv/qubes-lab/runs/2026-11-30-hostile2/improve/qubes-linux-kernel/scratch
R=/srv/qubes-lab/repos/qubes-linux-kernel
K=$S/ktree
cd $K
git -C $R show 39ce628:0001-xen-backends-security-hardening.patch > $S/old-0001-xen-backends-security-hardening.patch
python3 - <<'PY'
import re, pathlib
S = pathlib.Path("/srv/qubes-lab/runs/2026-11-30-hostile2/improve/qubes-linux-kernel/scratch")
text = (S / "old-0001-xen-backends-security-hardening.patch").read_text()
parts = re.split(r"(?m)^(?=diff --git )", text)
for part in parts[1:]:
    path = re.match(r"diff --git a/(\S+) ", part).group(1)
    (S / ("old-hunk-" + path.replace("/", "_") + ".diff")).write_text(part)
    print("split", path)
PY
git checkout -q -B hardening qubes-base
apply_old() { /usr/bin/patch -p1 --fuzz=0 --no-backup-if-mismatch -f -i "$S/old-hunk-$(echo $1 | tr / _).diff"; }
apply_old drivers/xen/xen-pciback/conf_space.c
git commit -q -a -F $S/msg-pciback.txt
python3 $S/netback_edit.py
git commit -q -a -F $S/msg-netback.txt
apply_old drivers/block/xen-blkback/xenbus.c
git commit -q -a -F $S/msg-blkback.txt
apply_old drivers/xen/evtchn.c
git commit -q -a -F $S/msg-evtchn.txt
apply_old drivers/xen/gntalloc.c
git commit -q -a -F $S/msg-gntalloc.txt
git log --format='%h %an <%ae> %s' qubes-base..hardening
git diff --stat qubes-base..hardening
git show hardening~3 -- drivers/net/xen-netback/netback.c | sed -n '/^diff/,$p'
