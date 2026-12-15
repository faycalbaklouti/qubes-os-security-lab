#!/bin/bash
# Read-only: how did the dom0 RPM keyring get its keys? (run in a dom0 installed from the official R4.3.2 ISO)
echo "boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname) $(date -u +%FT%TZ)"
rpm -q qubes-release anaconda-core
echo "== rpmdb keys with install time"
rpm -q gpg-pubkey --qf '%{NAME}-%{VERSION}-%{RELEASE}\tinstalled=%{INSTALLTIME:date}\t%{SUMMARY}\n'
echo "== first packages installed (install start) and qubes-release install time"
rpm -qa --qf '%{INSTALLTIME} %{INSTALLTIME:date} %{NAME}\n' | sort -n | sed -n '1p;$p'
rpm -q --qf 'qubes-release installed=%{INSTALLTIME:date}\n' qubes-release
echo "== anaconda logs"
ls -la /var/log/anaconda/ 2>/dev/null | head -30
echo "== ks-script logs mentioning import"
grep -l "rpm --import\|gpg-pubkey\|rpm-gpg" /var/log/anaconda/* 2>/dev/null
grep -n "post-scripts\|50-qubes\|Running kickstart %%post\|rpm --import" /var/log/anaconda/anaconda.log /var/log/anaconda/program.log 2>/dev/null | head -20
echo "== file times"
stat -c '%y %n' /root/anaconda-ks.cfg /root/original-ks.cfg /root/initial-setup-ks.cfg 2>/dev/null
echo "== which key verifies what: test rpmkeys against dom0 keyring"
echo "(templates keyring used by qvm-template:)"; ls /etc/qubes/repo-templates/keys/
echo "== journal for the delayed posttrans import"
journalctl -b -0 --no-pager -u 'run-*' 2>/dev/null | grep -i "rpm\|import" | head -5
