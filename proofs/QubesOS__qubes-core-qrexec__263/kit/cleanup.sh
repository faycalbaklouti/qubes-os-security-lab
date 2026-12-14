#!/bin/bash
. kit/lib.sh
exec > "$LOGS/cleanup.txt" 2>&1
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(ts)"
P=$P timeout 600 bash "$K/repro-cleanup.sh"
qvm-kill "$P-dvm" 2> /dev/null
qvm-remove -f "$P-dvm"
rm -f "/etc/qubes-rpc/$WHO" "/etc/qubes/policy.d/29-$P.policy"
echo "qubes left with the prefix: [$(qvm-ls --raw-data --fields NAME | grep "^$P-" | tr '\n' ' ')]"
echo "disposables left from $P-dvm: [$(qvm-ls --raw-data --fields NAME,TEMPLATE | awk -F'|' -v t="$P-dvm" '$2 == t {print $1}' | tr '\n' ' ')]"
echo "dom0 files left: [$(ls /etc/qubes-rpc/ /etc/qubes/policy.d/ | grep -e "$P" -e "$WHO" | tr '\n' ' ')]"
echo "packages: $(rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 | tr '\n' ' ')"
rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0
echo "rpm -V exit code $?"
sha256sum /usr/lib/python3*/site-packages/qrexec/policy/parser.py
echo "policy daemon: $(systemctl is-active qubes-qrexec-policy-daemon), qubesd: $(systemctl is-active qubesd)"
echo "prompt windows left: [$(prompt_windows | tr '\n' ' ')]"
echo "lock holders: [$(fuser /root/LOCK /root/LOCK.display 2>&1 | tr '\n' ' ')]"
echo "free Xen memory: $(xl info | awk '/free_memory/{print $3}') MiB"
swaplog "END removed $P-* qubes, 29-$P.policy and $WHO; packages $(rpm -q qubes-core-qrexec | tr '\n' ' ')"
echo "CLEANUP_DONE $(ts)"
