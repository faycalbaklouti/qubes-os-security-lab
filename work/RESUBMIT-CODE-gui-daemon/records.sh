#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
Q=$R/JUDGE-QUEUE
T=/srv/qubes-lab/tracker
echo "== host"; hostname; cat /proc/sys/kernel/random/boot_id; date -u +%FT%TZ
echo "== tracker HEAD"; git -C $T log -1 --format='%H %cI %s'
echo "== submissions.md rows for gui-daemon 193/198 and issues 11351/11368"
grep -n -E 'qubes-gui-daemon#19[38]|gui-daemon/pull/19[38]|11351|11368' $T/docs/submissions.md | cut -c1-600
echo "== queue: file names mentioning 193/198/11351/11368"
for d in items claimed done held; do
  echo "-- $d"
  ls $Q/$d | grep -i -E '193|198|11351|11368|gui-daemon|guid|pacat|mic' | head -40
done
echo "== queue: contents mentioning gui-daemon#193 / #198"
grep -l -r -E 'qubes-gui-daemon#19[38]|gui-daemon/pull/19[38]' $Q/items $Q/done $Q/held 2>/dev/null | head -40
echo "== claimed dirs mentioning"
ls $Q/claimed | grep -i -E 'gui-daemon|193|198' | head
echo "== lane dirs touching these PRs"
ls -d $R/*193* $R/*198* $R/*gui-daemon* $R/*GUI-DAEMON* $R/RESUBMIT-* $R/REV-* 2>/dev/null | head -60
echo "== proofs in tracker"
ls -la $T/proofs/QubesOS__qubes-gui-daemon__193/ $T/proofs/QubesOS__qubes-gui-daemon__198/ 2>&1 | head -80
echo "== advisories mentioning"
grep -l -r -E '11351|11368|gui-daemon#19[38]|gui-daemon/pull/19[38]' $T/advisories $T/README.md $T/docs 2>/dev/null | head -30
