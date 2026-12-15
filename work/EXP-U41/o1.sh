#!/bin/bash
R=/srv/qubes-lab/runs/completion-20261212
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
for l in EXP-U18 EXP-U2 EXP-U39 EXP-U34; do echo "=== $l"; ls -la $R/$l 2>&1 | head -40; [ -f $R/$l/STATUS ] && { echo -n "STATUS: "; cat $R/$l/STATUS; }; done
echo "=== dirs matching EXP-U*"; ls -d $R/EXP-U* | tr '\n' ' '; echo
echo "=== tracker grep sriov / SR-IOV / 1013"
cd /srv/qubes-lab/tracker && git log -1 --format='%H %cI' && grep -rIl -i 'sr-iov\|sriov\|virtual function' --include='*.md' --include='*.json' . 2>/dev/null | head -40
echo "--- submissions.md lines"; grep -n -i 'sriov\|sr-iov\|#1013\|core-admin/pull/1013\|pciback\|virtual function' docs/submissions.md | head -40
echo "=== JUDGE-QUEUE"; ls $R/JUDGE-QUEUE/ ; for d in items claimed done held; do echo "--- $d: $(ls $R/JUDGE-QUEUE/$d 2>/dev/null | wc -l)"; grep -rIl -i 'sriov\|sr-iov\|1013\|virtual function' $R/JUDGE-QUEUE/$d 2>/dev/null | head -20; done
