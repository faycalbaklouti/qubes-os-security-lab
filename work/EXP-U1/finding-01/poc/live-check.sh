#!/bin/bash
# Live read-only check on a bare-metal Qubes OS 4.3.2 dom0: the two acceptance commands that
# qubes-receive-updates runs on every RPM an UpdateVM sends, applied to a devel-key-signed build.
# Touches only /root/e2e/expu1/. Does not install anything and does not touch /var/lib/qubes/updates.
cd /root/e2e/expu1 || exit 1
echo "host: $(hostname)  boot_id: $(cat /proc/sys/kernel/random/boot_id)  date: $(date -u +%FT%TZ)"
cat /etc/qubes-release
rpm -q qubes-release qubes-core-dom0-linux qubes-rpm-oxide rpm
echo "KSM run: $(cat /sys/kernel/mm/ksm/run)"
echo "--- keys in dom0 rpmdb (with import time) ---"
rpm -qa gpg-pubkey --qf '%{VERSION}  %{INSTALLTIME:date}  %{SUMMARY}\n' | sort -k2
echo "--- key files in /etc/pki/rpm-gpg and the package that owns them ---"
for f in /etc/pki/rpm-gpg/*; do echo "$f  ($(rpm -qf "$f"))"; done
echo "--- keys named by dom0 repo sections (/etc/yum.repos.d, /etc/yum.real.repos.d, /etc/qubes/repo-templates) ---"
grep -h '^gpgkey' /etc/yum.repos.d/*.repo /etc/yum.real.repos.d/*.repo /etc/qubes/repo-templates/*.repo | sed 's/ //g' | sort | uniq -c
echo "--- installer log: how the extra keys got imported ---"
grep -h 'rpm --import' /var/log/anaconda/journal.log | cut -c1-200 | tail -4
grep -h -B1 -A2 'rpm --import' /usr/share/anaconda/post-scripts/50-qubes.ks 2>/dev/null
echo "--- the package (public file from yum.qubes-os.org/devel/current-testing/host/fc41/rpm/) ---"
sha256sum qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
rpm -qp --qf '%{NEVRA}  signature: %{RSAHEADER:pgpsig}\n' qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
echo "installed in dom0: $(rpm -q --qf '%{NEVRA}  signature: %{RSAHEADER:pgpsig}' qubes-rpm-oxide)"
echo "--- acceptance step 1 (qubes-receive-updates line 104): rpmcanon --allow-old-pkgs ---"
rm -f out.rpm
rpmcanon --allow-old-pkgs -- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm /root/e2e/expu1/out.rpm; echo "rpmcanon exit: $?"
echo "--- acceptance step 2 (line 110): rpmkeys -K with _pkgverify_level all ---"
LC_ALL=C rpmkeys -K '--define=_pkgverify_level all' '--define=_pkgverify_flags 0x0' -- /root/e2e/expu1/out.rpm; echo "rpmkeys exit: $?"
rm -f out.rpm
