#!/bin/bash
# EXP-U54-BSD-GUESTS phase A: follow docs/TESTER-GUIDE.md steps 1-2 in a shared lab dom0.
# Runs under flock /root/e2e/LOCK (dom0-global step: a third-party repo file in /etc/qubes/repo-templates).
# The repo file and key are removed again at the end, before the lock is released.
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@"; echo "[rc=$?]"; }
EXP_REPO=7c5008988b66ea593c67c67e10b894e91abefa8d12d0ee98c8f47fb652c46861
EXP_KEY=af9eabcc2ec85b33bda5edf840c1b20d7054038446dbe72bae5ae7f366abee6f
RT=/etc/qubes/repo-templates

echo "$(date -u +%FT%TZ) EXP-U54-BSD-GUESTS START third-party template repo file qubes-bsd-guests.repo and its key in $RT for 'qvm-template install openbsd-8' (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log

say "environment"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u
run cat /etc/qubes-release
run rpm -q qubes-core-admin-client python3-qubesadmin qubes-core-dom0 qubes-core-dom0-linux qubes-repo-templates xen-hypervisor rpm
run uname -r
run qubes-prefs updatevm
run qubes-prefs default_qrexec_timeout

say "state before"
run ls -la $RT $RT/keys
run sha256sum $RT/qubes-templates.repo $RT/keys/RPM-GPG-KEY-qubes-4.3-primary $RT/keys/RPM-GPG-KEY-qubes-4.3-templates-community
rpm -qa 'gpg-pubkey*' | sort > pre.gpg-pubkey.txt; run cat pre.gpg-pubkey.txt
ls -la /etc/yum.repos.d /etc/pki/rpm-gpg > pre.yum.txt 2>&1
qvm-ls --raw-list | sort > pre.qubes.txt
run rpm -q qubes-template-openbsd-8
sleep 1; touch marker.before; sleep 1

say "guide step 1: download the repository file and the key in a throwaway qube"
run qvm-create --class AppVM --template fedora-44-xfce --label red e2e-u54-dl
run qvm-prefs e2e-u54-dl memory 400
run qvm-prefs e2e-u54-dl maxmem 400
run qvm-start e2e-u54-dl
run qvm-run -p e2e-u54-dl 'curl -sSf -o qubes-bsd-guests.repo https://nio692001.github.io/qubes-bsd-guests/qubes-bsd-guests.repo && curl -sSf -o RPM-GPG-KEY-qubes-bsd-guests https://nio692001.github.io/qubes-bsd-guests/RPM-GPG-KEY-qubes-bsd-guests && sha256sum qubes-bsd-guests.repo RPM-GPG-KEY-qubes-bsd-guests'
echo "\$ qvm-run --pass-io e2e-u54-dl 'cat qubes-bsd-guests.repo' > qubes-bsd-guests.repo"
qvm-run --pass-io e2e-u54-dl 'cat qubes-bsd-guests.repo' > qubes-bsd-guests.repo; echo "[rc=$?]"
echo "\$ qvm-run --pass-io e2e-u54-dl 'cat RPM-GPG-KEY-qubes-bsd-guests' > RPM-GPG-KEY-qubes-bsd-guests"
qvm-run --pass-io e2e-u54-dl 'cat RPM-GPG-KEY-qubes-bsd-guests' > RPM-GPG-KEY-qubes-bsd-guests; echo "[rc=$?]"
run qvm-shutdown --wait e2e-u54-dl
run sha256sum qubes-bsd-guests.repo RPM-GPG-KEY-qubes-bsd-guests
[ "$(sha256sum < qubes-bsd-guests.repo | cut -d' ' -f1)" = "$EXP_REPO" ] && [ "$(sha256sum < RPM-GPG-KEY-qubes-bsd-guests | cut -d' ' -f1)" = "$EXP_KEY" ] || { echo "ABORT: downloaded files differ from the ones verified earlier"; echo "A-INSTALL-RESULT abort-hash"; exit 1; }
echo "both files match the copies verified against the release signature"
run cat qubes-bsd-guests.repo

say "guide step 1: put them in place and check the fingerprint"
run cp qubes-bsd-guests.repo $RT/
run cp RPM-GPG-KEY-qubes-bsd-guests $RT/keys/
run ls -la $RT $RT/keys
run gpg --show-keys --with-subkey-fingerprints $RT/keys/RPM-GPG-KEY-qubes-bsd-guests

say "guide step 2: list and install"
run qvm-template list --available --repoid=qubes-bsd-guests
run qvm-template info --available --repoid=qubes-bsd-guests openbsd-8
echo "\$ time qvm-template install openbsd-8"
T0=$(date +%s)
qvm-template install openbsd-8 2> >(tr '\r' '\n' | grep -v -E '^\s*$' | awk 'NR<=40 || /100%|Install|Error|error|fail|Warn|warn|Download|skipp/' >&2)
RC=$?
echo "[rc=$RC] elapsed $(( $(date +%s) - T0 )) s"

say "state after install"
run qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,MEMORY,VIRT_MODE openbsd-8
run qvm-prefs openbsd-8
run qvm-features openbsd-8
run qvm-tags openbsd-8
run qvm-volume info openbsd-8:root
run qvm-volume info openbsd-8:private
run rpm -q qubes-template-openbsd-8
rpm -qa 'gpg-pubkey*' | sort > post.gpg-pubkey.txt
echo "\$ diff pre.gpg-pubkey.txt post.gpg-pubkey.txt"; diff pre.gpg-pubkey.txt post.gpg-pubkey.txt && echo "(dom0 rpm keyring unchanged)"
ls -la /etc/yum.repos.d /etc/pki/rpm-gpg > post.yum.txt 2>&1
echo "\$ diff pre.yum.txt post.yum.txt"; diff pre.yum.txt post.yum.txt && echo "(dom0 package repositories and keys unchanged)"
run ls -la /var/lib/qubes/vm-templates/openbsd-8
run ls -la /var/cache/qvm-template
echo "\$ dom0 files newer than the marker (outside volatile and qubes state dirs)"
find /etc /usr /opt /root /home /boot /var/lib/qubes /var/lib/rpm /var/lib/dnf /var/spool -xdev -newer marker.before \( -type f -o -type l \) 2>/dev/null | grep -v -E "^$L/|^/var/lib/qubes/(qubes\.xml|backup/|\.qubes\.xml)|^/root/e2e/SWAP.log" | sort | head -100
echo "[end of list]"
run journalctl -b --no-pager -q -t qubesd --since "@$T0" -o cat
tail -n 60 /var/log/qubes/vm-openbsd-8.log 2>/dev/null
tail -n 40 /var/log/xen/console/guest-openbsd-8.log 2>/dev/null | cut -c1-200

say "restore the shared lab: remove the repository file and the key"
run rm -f $RT/qubes-bsd-guests.repo $RT/keys/RPM-GPG-KEY-qubes-bsd-guests
run ls -la $RT $RT/keys
run qvm-remove -f e2e-u54-dl
echo "$(date -u +%FT%TZ) EXP-U54-BSD-GUESTS END repo file and key removed from $RT; template qube openbsd-8 stays for the lane's test and is removed at the end (install rc=$RC)" >> /root/e2e/SWAP.log
echo "A-INSTALL-RESULT rc=$RC"
