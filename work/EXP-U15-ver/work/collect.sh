#!/bin/bash
# EXP-U15-ver: pull the evidence out of the private lab's dom0 into /srv/qubes-lab/runs/EXP-U15-ver/evidence (this host).
set -u
E=/srv/qubes-lab/runs/EXP-U15-ver/evidence
mkdir -p $E && cd /srv/e2e/exp-u15-ver-1
./d0 "cd /root/completion-20261212/EXP-U15-ver && tar -cf - --exclude='*.deb' --exclude='kit0*.tar' --exclude='./s' ." | tar -C $E -xf -
cp -f /srv/qubes-lab/runs/EXP-U15-ver/proof01/lab-host.txt $E/ 2>/dev/null
mkdir -p $E/build
cd /srv/qubes-lab/runs/EXP-U15-ver/build
cp -f build01-outer.sh build02-outer.sh build03-outer.sh inner0*.sh build03.out build02.out unit04.sh unit04.out inner-u04.sh build0*-*.log sums3-*.txt sums-sm-*.txt 0001-lockdown-v2.patch p02.patch p04.patch p05.patch $E/build/ 2>/dev/null
( cd /srv/qubes-lab/runs/EXP-U15-ver/build && sha256sum official/*.deb out-wf3/*/*.deb out-sm-*/*.deb ) > $E/build/package-sha256.txt
du -sh $E; find $E -type f | wc -l; find $E -type f -size +300k -printf '%s %P\n' | sort -rn | head -12
