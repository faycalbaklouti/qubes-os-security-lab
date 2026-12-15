#!/bin/bash
cd /root/completion-20261212/L4
for p in ${TPLS:-705 710 711 709 706 703}; do
  echo "A: mktpl $p $(date -u +%FT%TZ)"
  ./mktpl.sh e2e-l4-t$p rpms/rpm-pr$p > logs/mktpl-t$p.log 2>&1
  tail -n 1 logs/mktpl-t$p.log
done
touch logs/trackA.done
