#!/bin/bash
# JQ-R1 judge check (14 Dec 2026): does 'rpmkeys --dbpath DIR -K' trust only the keys imported into DIR?
# (qubes-receive-updates in revision bd41250 relies on it)
set -u
echo "container: $(. /etc/os-release; echo $PRETTY_NAME), $(rpm -q rpm)"
echo "_keyring=$(rpm --eval '%{?_keyring}') _keyringpath=$(rpm --eval '%{?_keyringpath}') _dbpath=$(rpm --eval '%_dbpath')"
v=$(rpm -E %fedora)
mkdir -p /tmp/p && dnf -q download --destdir=/tmp/p which >/dev/null 2>&1 || { echo "download failed"; exit 1; }
pkg=$(ls /tmp/p/*.rpm | head -1); echo "package: ${pkg##*/}"
K=( "--define=_pkgverify_level all" "--define=_pkgverify_flags 0x0" )
rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-$v-primary
echo "system keystore has the Fedora $v key: $(rpm -q gpg-pubkey --qf '%{VERSION} ' 2>/dev/null)"
echo "[1] -K with the system keystore:               $(rpmkeys -K "${K[@]}" -- "$pkg" 2>&1 | sed 's,.*: ,,')"
d=$(mktemp -d); echo "[2] -K --dbpath <empty dir>:                   $(rpmkeys -K --dbpath "$d" "${K[@]}" -- "$pkg" 2>&1 | sed 's,.*: ,,')"
other=$(ls /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-*-primary | grep -v "fedora-$v-primary" | tail -1)
d2=$(mktemp -d); rpmkeys --dbpath "$d2" --import -- "$other"
echo "[3] -K --dbpath <dir with ${other##*/}>: $(rpmkeys -K --dbpath "$d2" "${K[@]}" -- "$pkg" 2>&1 | sed 's,.*: ,,')"
d3=$(mktemp -d); cat "$other" /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-$v-primary > /tmp/two.asc; rpmkeys --dbpath "$d3" --import -- /tmp/two.asc
echo "[4] -K --dbpath <dir with both keys, one .asc>: $(rpmkeys -K --dbpath "$d3" "${K[@]}" -- "$pkg" 2>&1 | sed 's,.*: ,,')"
