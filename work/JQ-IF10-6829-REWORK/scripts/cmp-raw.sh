#!/bin/bash
L=/srv/qubes-lab/runs/completion-20261212/IF10-6829-REWORK
PL=/srv/qubes-lab/runs/completion-20261212/IF10-6829-REWORK/proof/QubesOS__qubes-core-admin__hvm-stubdom-netvm-change-v2
for f in 01-setup.sh 02-after-reboot.sh 05-repro.sh 06-regress.sh 08-swap.sh 09-default.sh common.sh guest-setup.sh; do
  a=$(sed -e 's#/root/completion-20261212/IF10-6829-REWORK#/root/test-6829#g' -e 's#e2e-if10rw#test#g' $L/work/labout/scripts/$f | sha256sum | cut -c1-16)
  b=$(sha256sum $PL/scripts/lab/$f | cut -c1-16)
  [ "$a" = "$b" ] && echo "same    $f $a" || { echo "DIFFERS $f raw-renamed=$a published=$b"; diff <(sed -e 's#/root/completion-20261212/IF10-6829-REWORK#/root/test-6829#g' -e 's#e2e-if10rw#test#g' $L/work/labout/scripts/$f) $PL/scripts/lab/$f | head -20; }
done
