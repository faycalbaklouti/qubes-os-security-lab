#!/bin/bash
# EXP-U15-ver: build the proof folders under $V/proof from $V/evidence, the patches and the READMEs.
set -eu
V=/srv/qubes-lab/runs/completion-20261212/EXP-U15-ver
E=$V/evidence
P=$V/proof
rm -rf $P && mkdir -p $P
# ---------- 01
D=$P/Whonix__whonix-firewall__lockdown-transaction
mkdir -p $D/patch $D/package-build $D/scripts/kit $D/shipped-18.9-1 $D/stable-19.5-1 $D/fix-19.5-1
cp $V/readme/README-01.md $D/README.md
cp $V/finding-01/patch/*.patch $D/patch/
cp $E/lab-host.txt $D/
cpdir() { mkdir -p "$2"; cp -r "$1"/. "$2"/; }
cpdir $E/A-stock-18.9-1 $D/shipped-18.9-1/failing-restart
mv $D/shipped-18.9-1/failing-restart/idle-reject-counter.log $D/shipped-18.9-1/
cpdir $E/sanity $D/shipped-18.9-1/baseline
cpdir $E/B0-stock-19.5-1-baseline $D/stable-19.5-1/baseline
cpdir $E/B-stock-19.5-1 $D/stable-19.5-1/failing-restart
mv $D/stable-19.5-1/failing-restart/lockdown-fn-test.log $D/stable-19.5-1/
cpdir $E/B2-stock-19.5-1-direct $D/stable-19.5-1/direct-reload
cpdir $E/B3-stock-19.5-1-boot $D/stable-19.5-1/boot-with-typo
cp $E/restart-b.log $D/stable-19.5-1/gateway-start.log
cpdir $E/C0-fix-19.5-1-baseline $D/fix-19.5-1/baseline
cpdir $E/C-fix-19.5-1 $D/fix-19.5-1/failing-restart
for f in lockdown-fn-test.log template-install.log gateway-start.log; do mv $D/fix-19.5-1/failing-restart/$f $D/fix-19.5-1/; done
cpdir $E/C2-fix-19.5-1-direct $D/fix-19.5-1/direct-reload
cpdir $E/C3-fix-19.5-1-boot $D/fix-19.5-1/boot-with-typo
cp $E/build/build03-outer.sh $E/build/inner03.sh $E/build/build03.out $E/build/build03-stock.log $E/build/build03-patched.log $E/build/sums3-*.txt $D/package-build/
grep whonix-firewall $E/build/package-sha256.txt > $D/package-build/package-sha256.txt
cp $E/run01.sh $E/boot01.sh $E/tmpl-install.sh $E/gw-up.sh $E/seq2.sh $E/runb.sh $E/restart-b.sh $D/scripts/
cp $V/kit01/* $D/scripts/kit/
rm -f $D/scripts/kit/circ.py
# ---------- 02
D=$P/Kicksecure__security-misc__pam-su-login-shell
mkdir -p $D/patch $D/logs $D/scripts $D/package-build
cp $V/readme/README-02.md $D/README.md
cp $V/finding-02/patch/*.patch $D/patch/
cp $E/low/02-before.log $E/low/02-after.log $E/low/02-after-rerun.log $E/low/shipped-template-check.log $D/logs/
cp $V/kit02/t02.sh $E/low.sh $D/scripts/
cp $E/build/build02-outer.sh $E/build/inner02.sh $E/build/build02.out $D/package-build/
grep security-misc $E/build/package-sha256.txt > $D/package-build/package-sha256.txt
# ---------- 04
D=$P/Kicksecure__security-misc__fm-shim-symlink-newline
mkdir -p $D/patch $D/logs $D/scripts $D/package-build
cp $V/readme/README-04.md $D/README.md
cp $V/finding-04/patch/*.patch $D/patch/
cp $E/low/04-before.log $E/low/04-after.log $E/low/shipped-template-check.log $D/logs/
cp $V/kit02/t04.sh $V/kit02/t04.py $E/low.sh $D/scripts/
cp $E/build/build02-outer.sh $E/build/inner02.sh $E/build/build02.out $E/build/unit04.sh $E/build/inner-u04.sh $E/build/unit04.out $D/package-build/
grep security-misc $E/build/package-sha256.txt > $D/package-build/package-sha256.txt
# ---------- 05
D=$P/Kicksecure__security-misc__remount-secure-level-parsing
mkdir -p $D/patch $D/logs $D/scripts $D/package-build
cp $V/readme/README-05.md $D/README.md
cp $V/finding-05/patch/*.patch $D/patch/
cp $E/low/05-*.log $E/low/shipped-template-check.log $D/logs/
cp $V/kit02/t05.sh $E/low.sh $D/scripts/
cp $E/build/build02-outer.sh $E/build/inner02.sh $E/build/build02.out $D/package-build/
grep security-misc $E/build/package-sha256.txt > $D/package-build/package-sha256.txt
# ---------- 03
D=$P/Whonix__uwt__curl-wrapper-proxy-options
mkdir -p $D/logs $D/scripts
cp $V/readme/README-03.md $D/README.md
cp $E/low/03-*.log $D/logs/
cp $V/kit02/t03.sh $V/kit02/t03-variant.sh $V/kit02/hdrlog.py $V/kit01/circ.py $E/low.sh $D/scripts/
[ -f $V/finding-03/variant.diff ] && cp $V/finding-03/variant.diff $D/
find $P -name '__pycache__' -prune -exec rm -rf {} + 2>/dev/null || true
echo "--- sizes"; du -sh $P/*; find $P -type f | wc -l
echo "--- strings to check before publishing"; grep -rIl -E "ip-172-|aws[0-9]|/srv/e2e|exp-u15-ver-1|ubuntu@|10\.0\.2\." $P | head -20 || true
