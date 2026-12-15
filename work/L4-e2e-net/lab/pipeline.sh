#!/bin/bash
# L4 lane pipeline in the lab dom0. Track A builds template clones with the PR RPMs;
# track B runs the scenarios (stock first, patched when its template is ready).
cd /root/completion-20261212/L4
mkdir -p logs
source ./lib.sh
waittpl() { while ! grep -q "MKTPL_DONE" logs/mktpl-$1.log 2>/dev/null; do
  grep -q "START_FAILED" logs/mktpl-$1.log 2>/dev/null && return 1
  [ -f logs/trackA.done ] && ! grep -q MKTPL_DONE logs/mktpl-$1.log 2>/dev/null && return 1
  sleep 30; done; }
trackA() {
  for p in ${TPLS:-704 705 710 711 709 706 703}; do
    echo "A: mktpl $p $(date -u +%FT%TZ)"
    ./mktpl.sh e2e-l4-t$p rpms/rpm-pr$p > logs/mktpl-t$p.log 2>&1
  done
  touch logs/trackA.done
}
step() { echo "B: $* $(date -u +%FT%TZ)"; }
trackB() {
  step s704 stock;  ./s704.sh stock fedora-44-xfce e2e-l4-fws > logs/s704-stock.log 2>&1
  step admin 999;   ./runadmin.sh 999 999 > logs/admin-999.log 2>&1
  step admin 1000;  ./runadmin.sh 1000 1000 > logs/admin-1000.log 2>&1
  if waittpl t704; then step s704 pr704; ./s704.sh pr704 e2e-l4-t704 e2e-l4-f704 > logs/s704-pr704.log 2>&1; qvm-shutdown -q e2e-l4-f704; fi
  step admin 1015;  ./runadmin.sh 1015 1015 > logs/admin-1015.log 2>&1
  step admin 1011;  ./runadmin.sh 1011 1011 > logs/admin-1011.log 2>&1
  step s705 stock;  ./s705.sh stock fedora-44-xfce > logs/s705-stock.log 2>&1
  if waittpl t705; then step s705 pr705; ./s705.sh pr705 e2e-l4-t705 > logs/s705-pr705.log 2>&1; fi
  step s710 stock;  ./s71x.sh stock fedora-44-xfce e2e-l4-fws 710 > logs/s710-stock.log 2>&1
  if waittpl t710; then step s710 pr710; ./s71x.sh pr710 e2e-l4-t710 e2e-l4-f710 710 > logs/s710-pr710.log 2>&1; qvm-shutdown -q e2e-l4-f710; fi
  step s711 stock;  ./s71x.sh stock fedora-44-xfce e2e-l4-fws 711 > logs/s711-stock.log 2>&1
  if waittpl t711; then step s711 pr711; ./s71x.sh pr711 e2e-l4-t711 e2e-l4-f711 711 > logs/s711-pr711.log 2>&1; qvm-shutdown -q e2e-l4-f711; fi
  step s709 stock;  ./s709.sh stock fedora-44-xfce > logs/s709-stock.log 2>&1
  if waittpl t709; then step s709 pr709; ./s709.sh pr709 e2e-l4-t709 > logs/s709-pr709.log 2>&1; fi
  touch logs/trackB.done
}
echo "pipeline start $(date -u +%FT%TZ)"
[ -n "${SKIP_A:-}" ] || trackA > logs/trackA.log 2>&1 &
trackB > logs/trackB.log 2>&1
wait
echo "pipeline end $(date -u +%FT%TZ)"
