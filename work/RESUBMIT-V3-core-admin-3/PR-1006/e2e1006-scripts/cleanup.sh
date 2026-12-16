#!/bin/bash
# remove the throwaway qubes of the #1006 run
P=e2e-rv3ca3-1006
for q in $(qvm-ls --raw-list | grep "^$P-"); do qvm-check -q --running $q && qvm-kill $q; done
sleep 5
for q in $(qvm-ls --raw-list | grep "^$P-"); do qvm-remove -f $q; done
echo "left: $(qvm-ls --raw-list | grep -c "^$P-")"
echo "$(date -u +%FT%TZ) RESUBMIT-V3-core-admin-3 NOTE END: throwaway qubes $P-* removed ($(qvm-ls --raw-list | grep -c "^$P-") left); packages: $(rpm -q qubes-core-dom0 libvirt-daemon-driver-libxl | tr '\n' ' ')(KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
