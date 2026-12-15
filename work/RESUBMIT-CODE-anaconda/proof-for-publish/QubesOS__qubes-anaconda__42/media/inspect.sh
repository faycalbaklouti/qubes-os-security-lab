#!/bin/sh
# Runs from the kickstart %pre of a second boot of the installer, with the same boot arguments as the
# install boot apart from the kickstart. The disk of the finished install is attached through a qcow2
# overlay, so nothing done here reaches the installed image.
D=/run/labdata
R=/run/installed
L=$R/var/log/anaconda
mkdir -p $D/out
exec > $D/out/collect.log 2>&1
note() { echo "COLLECT: $*" > /dev/console; sync; }
in_target() { chroot $R "$@"; }
say() { echo; echo "== $*"; }
sig() { in_target rpm -qp --nosignature --qf '%|RSAHEADER?{%{RSAHEADER:pgpsig}}:{%|DSAHEADER?{%{DSAHEADER:pgpsig}}:{none}|}|' "$1" 2>/dev/null | sed 's/.*Key ID //'; }

note "unlocking the installed disk"
luks=<redacted> -t TYPE=crypto_LUKS -o device | head -n 1)
printf %s lab-install-passphrase | cryptsetup open --key-file - "$luks" installed-luks
udevadm settle
vgchange --devicesfile "" -ay qubes_dom0
udevadm settle
mkdir -p $R
mount /dev/mapper/qubes_dom0-root $R
for d in proc sys dev; do mount --bind /$d $R/$d; done
mount --bind $D $R/mnt
S=/mnt/samples
O=/mnt/out
note "installed system mounted: $(findmnt -n -o SOURCE,FSTYPE $R)"

say "this boot (second boot of the installer)"
date -u +%Y-%m-%dT%H:%M:%SZ
echo "boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "kernel command line: $(cat /proc/cmdline)"
grep -E '^(Product|Version|UUID)=' /.buildstamp
echo "post-scripts in this installer image: $(ls /usr/share/anaconda/post-scripts | tr '\n' ' ')"
grep -A3 '^default_rpm_gpg_keys' /etc/anaconda/profile.d/qubesos.conf
sha256sum /etc/anaconda/profile.d/qubesos.conf /usr/share/anaconda/post-scripts/*.ks
echo "installed disk: $luks (LUKS), $(findmnt -n -o SOURCE,FSTYPE $R)"

say "install boot, from the logs Anaconda saved in the installed system"
echo "saved logs: $(ls $L | tr '\n' ' ')"
grep -m 1 -o 'Kernel command line: .*' $L/journal.log
grep -m 1 -o -E '/sbin/anaconda [0-9][0-9a-z.-]*' $L/anaconda.log
echo "kickstart the install ran (/root/original-ks.cfg) and ks-install.cfg:"
sha256sum $R/root/original-ks.cfg $D/ks-install.cfg
echo "--- packaging.log: keys Anaconda imported from the profile's list"
grep -E 'Importing GPG key|Failed to import the GPG key' $L/packaging.log
echo "--- journal.log: kickstart scripts it ran (the first one is the kickstart's own %pre)"
grep -E 'kickstart\.script: |program: Running.* /tmp/ks-script-' $L/journal.log | sed -E 's/^[A-Za-z]+ +[0-9]+ ([0-9:]+) [^ ]+ [^ ]+ /\1 /'
echo "--- journal.log: keys the qubes-release package's own scriptlet imports"
grep -m 1 -o 'rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora[^"]*' $L/journal.log | tr -s ' '

say "installed system"
in_target rpm -q qubes-release rpm qubes-rpm-oxide qubes-core-dom0-linux
grep -E '^VERSION_ID=' $R/etc/os-release
echo "key files in /etc/pki/rpm-gpg: $(ls $R/etc/pki/rpm-gpg | tr '\n' ' ')"

say "keys in the RPM database of the installed system"
in_target rpm -qa gpg-pubkey --qf '%{VERSION}  %{INSTALLTIME:date}  %{SUMMARY}\n' | sort

say "what the other post-scripts left"
echo "hostname: $(cat $R/etc/hostname)"
echo "default target: $(in_target systemctl get-default)"
echo "initial-setup.service: $(in_target systemctl is-enabled initial-setup.service)"
echo "template packages: $(ls $R/var/lib/qubes/template-packages | tr '\n' ' ')"
note "state recorded, checking sample packages"

say "the two checks qubes-receive-updates runs on a package sent by the UpdateVM"
for p in qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm; do
    echo "--- $p (signed with key $(sig $S/$p))"
    echo "\$ rpmcanon --allow-old-pkgs -- $p canon-$p"
    in_target rpmcanon --allow-old-pkgs -- $S/$p $O/canon-$p
    echo "exit $?"
    if [ -e $D/out/canon-$p ]; then
        echo "\$ rpmkeys -K '--define=_pkgverify_level all' '--define=_pkgverify_flags 0x0' -- canon-$p"
        in_target env LC_ALL=C rpmkeys -K "--define=_pkgverify_level all" "--define=_pkgverify_flags 0x0" -- $O/canon-$p
        echo "exit $?"
    fi
done

say "rpmkeys -K on one package per signing key"
tpl=$(cd $R && ls var/lib/qubes/template-packages/qubes-template-whonix-gateway-*.rpm | head -n 1)
for p in $S/bash-5.2.32-1.fc41.x86_64.rpm $S/qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm $S/qubes-ansible-1.1.0-1.3.fc41.noarch.rpm $S/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm /$tpl; do
    echo "--- $(basename $p) (signed with key $(sig $p))"
    in_target env LC_ALL=C rpmkeys -K "--define=_pkgverify_level all" "--define=_pkgverify_flags 0x0" -- $p | sed 's|^.*/||'
done
note "sample packages checked, checking the copied template with qvm-template"

say "qvm-template's own check of the Whonix template the installer copied (first boot installs it with --nogpgcheck)"
in_target python3 - "/$tpl" <<'PY'
import sys
from qubesadmin.tools.qvm_template import verify_rpm
path = sys.argv[1]
key = "/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community"
print("verify_rpm against", key, "->", verify_rpm(path, key)["name"])
print("verify_rpm with nogpgcheck=True ->", verify_rpm(path, key, nogpgcheck=True)["name"])
PY
echo "exit $?"

echo; echo "== end $(date -u +%Y-%m-%dT%H:%M:%SZ)"
mkdir -p $D/out/install-logs
cp $L/anaconda.log $L/packaging.log $L/program.log $L/journal.log $L/ks-script-*.log $R/root/original-ks.cfg $D/out/install-logs/
umount $R/mnt $R/dev $R/sys $R/proc
umount $R
vgchange --devicesfile "" -an qubes_dom0
cryptsetup close installed-luks
sync
exec > /dev/null 2>&1
umount $D
echo "COLLECT-DONE" > /dev/console
sleep 3
poweroff -f
