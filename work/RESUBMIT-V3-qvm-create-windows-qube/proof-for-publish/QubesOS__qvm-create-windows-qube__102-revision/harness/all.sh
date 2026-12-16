#!/bin/bash
# all.sh: the six install.sh runs, one after another
D=/root/e2e/install-sh-test
bash $D/setupnet.sh < /dev/null
for r in "fedora stock tampered" "fedora fix tampered" "fedora fix genuine" "fedora revert tampered" "debian fix genuine" "debian fix tampered"; do
  bash $D/run.sh $r > /dev/null 2>&1 < /dev/null
  echo "RUN-DONE $r $(date -u +%T) $(grep -h "exit code" $D/logs/install-${r// /-}.log)"
done
echo ALL-RUNS-DONE
