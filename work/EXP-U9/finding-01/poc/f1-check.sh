#!/bin/bash
# Finding 1, step 1 (read-only): run the exact signature check of the shipped
# /usr/libexec/qubes/qubes-receive-updates on a package signed with the
# "Qubes OS Devel Host Packages Signing Key", first against the dom0 RPM keyring
# as the R4.3.2 installer left it, then against a keyring that holds only the
# three keys qubes-release's own %posttrans imports.
set -u
D=/root/e2e/EXP-U9
cd "$D" || exit 1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
cat /etc/qubes-release
rpm -q qubes-release anaconda-core qubes-core-dom0-linux rpm
echo
echo "### the check in the shipped receiver"
grep -n "'rpmcanon'\|rpm_argv = \|_pkgverify_flags\|gpg_ok_suffix = " /usr/libexec/qubes/qubes-receive-updates
echo
echo "### keys in the dom0 RPM keyring"
rpm -q gpg-pubkey --qf '%{VERSION}-%{RELEASE}  %{SUMMARY}\n'
echo
echo "### keys that qubes-release's %posttrans imports"
rpm -q --scripts qubes-release | sed -n '/^import_keys=/,/unstable/p'
echo
for f in qubes-release-4.4-0.1.9.fc41.noarch.rpm qubes-release-notes-4.4-0.1.9.fc41.noarch.rpm; do
  sha256sum "$f"
  echo "### A. system keyring (as installed): $f"
  rpmcanon --allow-old-pkgs -- "$D/$f" "$D/canon-A.rpm"; echo "rpmcanon exit=$?"; rm -f "$D/canon-A.rpm"
  LC_ALL=C rpmkeys -K '--define=_pkgverify_level all' '--define=_pkgverify_flags 0x0' -- "$D/$f"; echo "rpmkeys exit=$?"
done
echo
echo "### B. same check, keyring with only the keys %posttrans imports"
K=$(mktemp -d "$D/intended-keyring.XXXXXX")
rpm --dbpath "$K" --initdb
rpm --dbpath "$K" --import /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-unstable
rpm --dbpath "$K" -q gpg-pubkey --qf '%{VERSION}-%{RELEASE}  %{SUMMARY}\n'
for f in qubes-release-4.4-0.1.9.fc41.noarch.rpm qubes-release-notes-4.4-0.1.9.fc41.noarch.rpm; do
  rpmcanon "--dbpath=$K" --allow-old-pkgs -- "$D/$f" "$D/canon-B.rpm"; echo "rpmcanon exit=$?"; rm -f "$D/canon-B.rpm"
  LC_ALL=C rpmkeys --dbpath "$K" -K '--define=_pkgverify_level all' '--define=_pkgverify_flags 0x0' -- "$D/$f"; echo "rpmkeys exit=$?"
done
rm -rf "$K"
echo
echo "### context"
echo "updatevm=$(qubes-prefs updatevm)"
grep -rn "ReceiveUpdates" /etc/qubes/policy.d/ | head
cat /etc/yum.real.repos.d/qubes-cached.repo | grep -v '^#'
ls -la /var/lib/qubes/updates/ 2>&1 | head
