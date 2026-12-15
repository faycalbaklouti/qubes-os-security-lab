#!/bin/bash
# RESUBMIT-CODE-core-admin-linux: lab rcal254 preparation in dom0, with the stock tooling (qubes-core-dom0-linux 4.3.26)
# (setup.sh of the published #254 proof, with W changed)
W=/root/completion-20261212/RESUBMIT-CODE-core-admin-linux
K=(--define=_pkgverify_level\ all --define=_pkgverify_flags\ 0x0)
echo "=== setup $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-core-dom0-linux qubes-release qubes-utils qubes-utils-libs python3-libdnf5 tzdata qubes-rpm-oxide
echo
echo '$ qubes-dom0-update -y qubes-release'
qubes-dom0-update -y qubes-release 2>&1 | grep -v '^[[:space:]]*$' | tail -n 15; echo "exit ${PIPESTATUS[0]}"
echo
echo '$ qubes-dom0-update -y --enablerepo=qubes-dom0-current-testing qubes-utils-libs qubes-utils python3-libdnf5'
qubes-dom0-update -y --enablerepo=qubes-dom0-current-testing qubes-utils-libs qubes-utils python3-libdnf5 2>&1 |
    grep -v '^[[:space:]]*$' | tail -n 15; echo "exit ${PIPESTATUS[0]}"
rpm -q qubes-release qubes-utils qubes-utils-libs python3-libdnf5
echo
echo "--- stand-in R4.4 key, placed and imported the way qubes-dist-upgrade STAGE 2 does it for the next release"
install -m 0644 "$W/in/RPM-GPG-KEY-qubes-4.4-primary" /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.4-primary
rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.4-primary
rpm -qa gpg-pubkey --qf '  %{VERSION}  %{SUMMARY}\n' | sort
d=$(mktemp -d); mkdir -p "$d/empty"
pkg=$W/in/r44/qubes-release-4.3-6.fc41.noarch.rpm
echo "$(basename "$pkg") (stand-in-signed copy) checked against:"
echo "  an empty key database:  $(rpmkeys -K --dbpath "$d/empty" "${K[@]}" -- "$pkg" 2>&1 | sed 's,.*: ,,')"
rpmkeys --dbpath "$d/k44" --import /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.4-primary
echo "  the stand-in key only:  $(rpmkeys -K --dbpath "$d/k44" "${K[@]}" -- "$pkg" 2>&1 | sed 's,.*: ,,')"
rpmkeys --dbpath "$d/k43" --import /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
echo "  the R4.3 key only:      $(rpmkeys -K --dbpath "$d/k43" "${K[@]}" -- "$pkg" 2>&1 | sed 's,.*: ,,')"
rm -rf "$d"
cp "$W"/in/*.sh "$W/"
echo "=== setup done $(date -u +%FT%TZ)"
