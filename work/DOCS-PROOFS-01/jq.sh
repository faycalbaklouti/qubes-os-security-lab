#!/bin/sh
cd /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE || exit 1
for f in done/CT-20261214-Kicksecure-privleap-11.md done/EXP-U13-ver-img-converter-mv-T-pr.md done/EXP-U9-ver-oemdrv-autoload.md done/L4-wg2-core-wg-2-body.md done/L5b-privleap-12-body.md done/QUBSD-14-issue13-comment.md done/QUBSD-14-pr14-rebase.md done/R2-anaconda-addon-30-reply.md held/EXP-U12-ver-pdf-output-symlink.md held/SEC-KIND-SWEEP-20261214-Kicksecure-tor-control-panel-6.md held/SEC-KIND-SWEEP-20261214-Kicksecure-tor-control-panel-7.md held/SEC-KIND-SWEEP-20261214-QubesOS-qubes-antievilmaid-49.md held/SEC-KIND-SWEEP-20261214-QubesOS-qubes-issues-11382.md; do
  echo "######## $f ($(wc -c < $f) bytes, $(date -u -r $f +%FT%TZ))"
  head -c 2200 "$f"
  echo
done
