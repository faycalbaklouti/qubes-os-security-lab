#!/bin/sh
set -eu
. /root/e2e/U45A2/env.sh
b=$d/logs/baseline
mkdir -p "$b"
rpm -qa | sort > "$b/rpm-qa.txt"
qvm-ls --raw-data --fields NAME,CLASS,STATE | sort > "$b/qvm-ls.txt"
qubes-prefs > "$b/qubes-prefs.txt"
ls -la /etc/qubes/policy.d /run/qubes/policy.d > "$b/policy-dirs.txt" 2>&1
(cd /etc/qubes/policy.d && find . -type f -exec sha256sum {} + | sort -k 2) > "$b/policy-etc.sha256"
ls -la /etc/ansible > "$b/etc-ansible.txt" 2>&1 || true
ls -la /root/.ansible > "$b/root-ansible.txt" 2>&1 || true
rpm -Va > "$b/rpm-Va.txt" 2>&1 || true
{
    echo "boot_id $(cat /proc/sys/kernel/random/boot_id)"
    echo "KSM run=$(cat /sys/kernel/mm/ksm/run)"
    xl info | grep -E '^(xen_version|total_memory|free_memory)'
    uname -r
    rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin qubes-core-qrexec qubes-core-qrexec-dom0 xen-hypervisor
    cat /etc/qubes-release
} > "$b/versions.txt"
cat "$b/versions.txt"
wc -l "$b/rpm-qa.txt" "$b/qvm-ls.txt"
