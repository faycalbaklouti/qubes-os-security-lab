#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/90-contrib.log 2>&1
echo "=== EXP-U51 90-contrib $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
set -u
echo "### before"; rpm -q qubes-repo-contrib qvm-screenshot-tool; ls /etc/yum.repos.d/ | grep -i contrib; rpm -q gpg-pubkey --qf '%{name}-%{version}-%{release} %{summary}\n'
echo "### page: sudo qubes-dom0-update qubes-repo-contrib"
qubes-dom0-update -y qubes-repo-contrib 2>&1 | tail -12
rpm -q qubes-repo-contrib && rpm -ql qubes-repo-contrib
for f in /etc/yum.repos.d/qubes-contrib*.repo; do echo "== $f"; grep -v '^#' $f | sed '/^$/d'; done
for k in $(grep -h '^gpgkey' /etc/yum.repos.d/qubes-contrib*.repo | sed 's#.*file://##' | sort -u); do echo "== key $k"; gpg --show-keys --with-fingerprint $k 2>&1 | head -4; done
echo "== main dom0 key"; for k in /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4*-primary; do gpg --show-keys --with-fingerprint $k 2>&1 | head -3; done
echo "### page: sudo qubes-dom0-update --clean qvm-screenshot-tool"
qubes-dom0-update --clean -y qvm-screenshot-tool 2>&1 | tail -15
rpm -q qvm-screenshot-tool && rpm -qi qvm-screenshot-tool | grep -E "^(Signature|Vendor|Packager|Source RPM)"
echo "### keys rpm now trusts in dom0"; rpm -q gpg-pubkey --qf '%{name}-%{version}-%{release} %{summary}\n'
echo "### restore dom0 (remove both packages; drop the key the install imported, if any)"
dnf -y -q remove qvm-screenshot-tool qubes-repo-contrib 2>&1 | tail -3
for k in $(rpm -q gpg-pubkey --qf '%{name}-%{version}-%{release} %{summary}\n' | grep -i contrib | awk '{print $1}'); do rpm -e $k && echo "removed $k"; done
rpm -q qubes-repo-contrib qvm-screenshot-tool; ls /etc/yum.repos.d/ | grep -i contrib || echo "no contrib repo files"

echo "=== END 90-contrib $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/90-contrib.done
