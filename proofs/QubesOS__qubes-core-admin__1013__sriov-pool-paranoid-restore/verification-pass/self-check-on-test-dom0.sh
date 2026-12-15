#!/bin/bash
# Read-only: the "Am I affected?" commands of the sriov-pool advisory, run in a dom0 without the pull request.
echo "# host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) kernel=$(uname -r) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q qubes-core-dom0 qubes-core-admin-client qubes-core-qrexec-dom0
echo "--- check 1: is the sriov-pool extension installed?"
ls /usr/lib/python3*/site-packages/qubes/ext/sriov.py; echo "exit=$?"
echo "--- the directory that would hold it"
ls -d /usr/lib/python3*/site-packages/qubes/ext; echo "exit=$?"
echo "--- a feature that is not set: no value, exit status 1"
qvm-features dom0 sriov-pool; echo "exit=$?"
echo "--- a qube that does not exist: an error message, exit status 2"
qvm-features no-such-qube sriov-pool; echo "exit=$?"
echo "--- loop over all qubes"
for q in $(qvm-ls --raw-list); do
  v=$(qvm-features "$q" sriov-pool) && echo "$q sriov-pool=$v"
done
echo "loop done, qubes checked: $(qvm-ls --raw-list | wc -l)"
