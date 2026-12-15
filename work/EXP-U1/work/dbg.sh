rpmkeys --import /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
rpmkeys --import /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
rpm -q gpg-pubkey
cd /tmp && dnf -q download qubes-rpm-oxide --repo=qubes-dom0-current --arch=x86_64 2>/dev/null; dnf -q download --repo=fedora basesystem 2>/dev/null
for f in *.rpm; do rpmcanon --allow-old-pkgs -- $f /tmp/out-$f; echo "rc=$? $f"; done
mkdir -p /var/tmp/t && for f in qubes-rpm-oxide*.rpm basesystem*.rpm; do rpmcanon --allow-old-pkgs -- $f /var/tmp/t/$f; echo "rc=$? $f (/var/tmp tmpfs)"; done
df -T /tmp /var/tmp | cat
