#!/bin/bash
# Read-only: which signature tags dom0's package database keeps for the installed tool and for all packages.
echo "## rpm signature tags in dom0's package database date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
echo "## the tool, as stage 3 installed it through qubes-dom0-update"
rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE}\n  header and payload (SIGPGP): %{SIGPGP:pgpsig}\n  header only (RSAHEADER): %{RSAHEADER:pgpsig}\n  installed: %{INSTALLTIME:date}\n' qubes-dist-upgrade
rpm -V qubes-dist-upgrade && echo "rpm -V clean"
sha256sum /usr/lib/qubes/qubes-dist-upgrade-r4.3.sh
echo "## all packages, by the tags they carry (pgp: SIGPGP present, rsa: RSAHEADER present)"
rpm -qa --qf '%|SIGPGP?{pgp}:{nopgp}| %|RSAHEADER?{rsa}:{norsa}|\n' | sort | uniq -c
