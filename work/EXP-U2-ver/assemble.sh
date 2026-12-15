#!/bin/bash
set -e
L=/srv/qubes-lab/runs/completion-20261212/EXP-U2-ver
cd $L; rm -rf work/x; mkdir -p work/x/bm work/x/lab; tar -xzf work/perf3bm.tgz -C work/x/bm; tar -xzf work/aws4lab.tgz -C work/x/lab
BM=work/x/bm; LAB=work/x/lab
for n in 01 02 03 04 05 06; do mkdir -p proof/finding-$n; done
# 01
mkdir -p proof/finding-01/bare-metal proof/finding-01/nested-lab proof/finding-01/unit
cp $BM/logs/f01-before-stock.log $BM/logs/f01-after-patched.log $BM/logs/swap-in.log $BM/logs/swap-out.log proof/finding-01/bare-metal/
cp $LAB/logs-nested/f01-before-stock.log $LAB/logs-nested/f01-after-patched.log proof/finding-01/nested-lab/
cp $LAB/t01c.sh $LAB/t01c.log proof/finding-01/nested-lab/; mv proof/finding-01/nested-lab/t01c.log proof/finding-01/nested-lab/devices-denied-check.log; mv proof/finding-01/nested-lab/t01c.sh proof/finding-01/nested-lab/devices-denied-check.sh
cp $LAB/unit/f01-*.log proof/finding-01/unit/
cp patches/qubes-app-linux-usb-proxy-*.patch proof/finding-01/
# 03
mkdir -p proof/finding-03/bare-metal proof/finding-03/nested-lab proof/finding-03/unit
cp $BM/logs/f03-before-stock.log $BM/logs/f03-after-patched.log $BM/logs/f03-regression-patched.log $BM/logs/swap-in.log $BM/logs/swap-out.log proof/finding-03/bare-metal/
cp $LAB/logs-nested/f03-*.log proof/finding-03/nested-lab/
cp $LAB/t03a.sh proof/finding-03/nested-lab/losetup-r-device.sh; cp $LAB/t03a.log proof/finding-03/nested-lab/losetup-r-device.log
cp $LAB/unit/f03-*.log proof/finding-03/unit/
cp patches/qubes-core-admin-main.patch patches/qubes-core-admin-v4.3.53.patch proof/finding-03/
# 05
mkdir -p proof/finding-05/bare-metal proof/finding-05/unit
cp $BM/logs/f05-before-stock.log $BM/logs/f05-after-patched.log $BM/logs/swap-in.log $BM/logs/swap-out.log proof/finding-05/bare-metal/
cp $LAB/unit/f05-*.log proof/finding-05/unit/ 2>/dev/null || true
cp proof/unit/f05-client-main-before-after.log proof/finding-05/unit/
cp patches/qubes-core-admin-client-*.patch proof/finding-05/
# 02
cp $BM/t02a.sh $BM/t02a.log $BM/t02b.sh $BM/t02b.log $BM/t02c.sh $BM/t02c.log $BM/t02d.sh $BM/t02d.log proof/finding-02/
for f in a b c d; do mv proof/finding-02/t02$f.sh proof/finding-02/perf3bm-no-devices-file-$f.sh; mv proof/finding-02/t02$f.log proof/finding-02/perf3bm-no-devices-file-$f.log; done
cp $LAB/t02n.sh proof/finding-02/stock-install-control.sh; cp $LAB/t02n.log proof/finding-02/stock-install-control.log
cp mkpv.sh proof/finding-02/make-pv-image.sh
grep -n "system.devices" /srv/qubes-lab/runs/completion-20261212/INFRA2/prep-image.sh > proof/finding-02/lab-artifact-prep-image-line.txt
# 06
cp $LAB/t06.sh proof/finding-06/label-glob-check.sh; cp $LAB/t06.log proof/finding-06/label-glob-check.log
# shared scripts
mkdir -p proof/scripts; cp $BM/e2e/lib.sh $BM/e2e/phaseA.sh $BM/e2e/phaseB.sh $BM/e2e/t05.py proof/scripts/
cp mkpatch01.py mkpatch03.py mkpatch05.py buildrpm.sh proof/scripts/
sha256sum rpms/*/*.rpm > proof/scripts/rpm-sha256.txt
rm -rf proof/unit work/x
# the session token of nothing; scan for secrets/IPs
grep -rIlE "ghp_|github_pat_|BEGIN (RSA|OPENSSH)|[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+" proof patches || echo "no secret/IP pattern hits"
find proof -type f | sort
