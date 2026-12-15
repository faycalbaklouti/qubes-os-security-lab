#!/bin/bash
set -u
L=/root/e2e/exp-u66
cd "$L" || exit 1
exec > "$L/A-install-drop2-v2.log" 2>&1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }
RT=/etc/qubes/repo-templates
RPM="$L/qubes-template-openbsd-8-8.0.2-1.noarch.rpm"

echo "$(date -u +%FT%TZ) EXP-U66 START third-party template repo file qubes-bsd-guests.repo and key in $RT for qvm-template install openbsd-8 (drop 2, 8.0.2-1) (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log

say "environment"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u
run cat /etc/qubes-release
run rpm -q qubes-core-admin-client python3-qubesadmin qubes-core-dom0 qubes-core-dom0-linux qubes-repo-templates xen-hypervisor rpm
run uname -r
run qubes-prefs check_updates_vm
run qubes-prefs default_qrexec_timeout

say "state before"
run ls -la $RT $RT/keys
rpm -qa 'gpg-pubkey*' | sort > pre.gpg-pubkey.txt; run cat pre.gpg-pubkey.txt
ls -la /etc/yum.repos.d /etc/pki/rpm-gpg > pre.yum.txt 2>&1
run rpm -q qubes-template-openbsd-8
sleep 1; touch marker.before; sleep 1

say "place repo file and key in $RT"
run cp "$L/qubes-bsd-guests.repo" "$RT/"
run cp "$L/RPM-GPG-KEY-qubes-bsd-guests" "$RT/keys/"
run ls -la $RT $RT/keys
run gpg --batch --show-keys --with-subkey-fingerprints "$RT/keys/RPM-GPG-KEY-qubes-bsd-guests"

say "negative test: stock keyring must reject drop 2 RPM"
run qvm-template --yes install "$RPM"

say "positive test: install drop 2 RPM with project release key"
T0=$(date +%s)
qvm-template --yes --keyring "$RT/keys/RPM-GPG-KEY-qubes-bsd-guests" install "$RPM" </dev/null 2>&1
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
diff pre.gpg-pubkey.txt post.gpg-pubkey.txt && echo "(dom0 rpm keyring unchanged)"
ls -la /etc/yum.repos.d /etc/pki/rpm-gpg > post.yum.txt 2>&1
diff pre.yum.txt post.yum.txt && echo "(dom0 package repositories and keys unchanged)"
run ls -la /var/lib/qubes/vm-templates/openbsd-8
find /etc /usr /opt /root /home /boot /var/lib/qubes /var/lib/rpm /var/lib/dnf /var/spool -xdev -newer marker.before \( -type f -o -type l \) 2>/dev/null | grep -v -E "^$L/|^/var/lib/qubes/(qubes\.xml|backup/|\.qubes\.xml)|^/root/e2e/SWAP.log" | sort | head -100
echo "[end of list]"
tail -n 60 /var/log/qubes/vm-openbsd-8.log 2>/dev/null
tail -n 40 /var/log/xen/console/guest-openbsd-8.log 2>/dev/null | cut -c1-200

say "cleanup repo file and key before releasing LOCK"
run rm -f "$RT/qubes-bsd-guests.repo" "$RT/keys/RPM-GPG-KEY-qubes-bsd-guests"
run rm -rf /root/.gnupg
run ls -la $RT $RT/keys
echo "$(date -u +%FT%TZ) EXP-U66 END repo file and key removed from $RT; openbsd-8 template kept for lane testing (install rc=$RC)" >> /root/e2e/SWAP.log
echo "A-INSTALL-DROP2-V2-DONE rc=$RC"
