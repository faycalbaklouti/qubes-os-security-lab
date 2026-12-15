#!/bin/bash
# EXP-U66-ver L1: install the verified drop 2 template on aws4 lab1 under /root/e2e/LOCK, then restore dom0.
set -u
L=/root/completion-20261212/exp-u66-ver
RPM=$L/qubes-template-openbsd-8-8.0.2-1.noarch.rpm
RT=/etc/qubes/repo-templates
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }

say "environment"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u
run cat /etc/qubes-release
run rpm -q qubes-core-admin-client qubes-core-dom0 qubes-core-dom0-linux qubes-repo-templates xen-hypervisor kernel-latest-qubes-vm
run uname -r
run qubes-prefs check_updates_vm
run qubes-prefs default_qrexec_timeout
run xl info free_memory
run sha256sum "$RPM"
GNUPG_BEFORE=no; [ -e /root/.gnupg ] && GNUPG_BEFORE=yes
echo "/root/.gnupg existed before: $GNUPG_BEFORE"
rpm -qa 'gpg-pubkey*' | sort > pre.gpg-pubkey.txt
ls -la /etc/yum.repos.d > pre.yum.repos.txt

say "take /root/e2e/LOCK"
exec 9>/root/e2e/LOCK
flock -w 3600 9 || { echo "LOCK not taken"; exit 1; }
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) EXP-U66-ver START install qubes-template-openbsd-8-8.0.2-1 (drop 2) as openbsd-8 with qvm-template --keyring (key file in the lane dir, no repo file in $RT); no dom0 package change (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log

say "negative check: stock keyring must reject the drop 2 RPM"
run qvm-template --yes install "$RPM"

say "install with the project's release key given as --keyring (a local RPM is checked against --keyring only)"
T0=$(date +%s)
run qvm-template --yes --keyring "$L/RPM-GPG-KEY-qubes-bsd-guests" install "$RPM"
echo "install took $(( $(date +%s) - T0 )) s"

say "check dom0 repo config untouched, release the lock"
if [ "$GNUPG_BEFORE" = no ] && [ -e /root/.gnupg ]; then run rm -rf /root/.gnupg; fi
run ls -la $RT $RT/keys
rpm -qa 'gpg-pubkey*' | sort > post.gpg-pubkey.txt
ls -la /etc/yum.repos.d > post.yum.repos.txt
cmp -s pre.gpg-pubkey.txt post.gpg-pubkey.txt && echo "dom0 rpm keyring unchanged" || echo "dom0 rpm keyring CHANGED"
cmp -s pre.yum.repos.txt post.yum.repos.txt && echo "dom0 /etc/yum.repos.d unchanged" || echo "dom0 /etc/yum.repos.d CHANGED"
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) EXP-U66-ver END template install attempt finished; $RT untouched; keyring and yum repos unchanged check above" >> /root/e2e/SWAP.log
flock -u 9; exec 9>&-

say "state after install (features as qvm-template left them)"
run qvm-ls --raw-data --fields NAME,STATE,CLASS,MEMORY,VIRT_MODE openbsd-8
run qvm-prefs openbsd-8 qrexec_timeout
run qvm-prefs openbsd-8 memory
run qvm-features openbsd-8
echo "L1-DONE"
