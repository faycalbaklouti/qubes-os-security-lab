#!/bin/bash
D=/root/e2e/run
cd "$D" || exit 1
rm -f logs/run2.done
bash stage/normal-use2.sh stock arch-control-normal "$D/stage/pkgs-ctl1" > logs/normal-use-stock.log 2>&1 &
bash stage/normal-use2.sh revision arch-revision-normal "$D/stage/pkgs-r712-6" > logs/normal-use-revision.log 2>&1 &
wait
echo "RUN2_DONE $(date -u +%FT%TZ)" > logs/run2.done
