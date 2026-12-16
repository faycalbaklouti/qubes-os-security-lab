#!/bin/bash
# cleanup.sh: remove every qube this test created on the host and the bulky inputs; logs and scripts stay
D=/root/e2e/install-sh-test
for q in $(qvm-ls --raw-data --fields name | grep "^e2e-rv3w-"); do qvm-kill "$q" >/dev/null 2>&1; done
for q in $(qvm-ls --raw-data --fields name | grep "^e2e-rv3w-" | grep -v -E "tpl$"); do qvm-remove -f "$q" < /dev/null 2>&1 | tail -1; done
for q in e2e-rv3w-ftpl e2e-rv3w-dtpl; do qvm-check -q "$q" 2>/dev/null && qvm-remove -f "$q" < /dev/null 2>&1 | tail -1; done
rm -rf $D/ns $D/pkgs $D/mirrors $D/qwt
left=$(qvm-ls --raw-data --fields name | grep -c "^e2e-rv3w-")
echo "$(date -u +%FT%TZ) RESUBMIT-V3-qvm-create-windows-qube NOTE END: removed the throwaway qubes e2e-rv3w-* ($left left); no dom0 file or package was changed (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
tail -1 /root/e2e/SWAP.log
ls /usr/bin/qvm-create-windows-qube /usr/lib/qubes/qubes-windows-tools.iso 2>&1
ls $D
