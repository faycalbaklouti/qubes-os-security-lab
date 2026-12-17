#!/bin/bash
# R44-LAB-EXP-U36: update the u36v dom0 and the two default templates to the newest rdevel/current-testing builds (plan 1.3 item 5).
D=/root/e2e/u36v-lab
mkdir -p $D
exec > $D/update.log 2>&1 < /dev/null
echo "== $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id) updatevm=$(qubes-prefs updatevm)"
rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n' | sort > $D/rpm-before-update.txt
qubes-dom0-update -y --enablerepo=qubes-dom0-current-testing openssh-server < /dev/null
echo "== openssh-server rc=$? $(date -u +%T)"
qubes-dom0-update -y --enablerepo=qubes-dom0-current-testing < /dev/null
echo "== dom0 full update rc=$? $(date -u +%T)"
qubes-dom0-update -y --enablerepo=qubes-dom0-current-testing --check-only < /dev/null
echo "== dom0 check-only rc=$? $(date -u +%T)"
rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n' | sort > $D/rpm-after-update.txt
echo "packages changed or added: $(diff $D/rpm-before-update.txt $D/rpm-after-update.txt | grep -c '^>')"
rpm -q qubes-release xen-hypervisor kernel qubes-core-dom0 qubes-core-dom0-linux qubes-core-qrexec-dom0 python3-qubesadmin qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure qubes-gui-daemon openssh-server
qvm-run -p -u root fedora-44-xfce 'dnf -y upgrade' < /dev/null
echo "== fedora-44-xfce dnf upgrade rc=$? $(date -u +%T)"
qvm-run -p -u root debian-13-xfce 'apt-get update && DEBIAN_FRONTEND=noninteractive apt-get -y -o Dpkg::Options::=--force-confold upgrade' < /dev/null
echo "== debian-13-xfce apt-get upgrade rc=$? $(date -u +%T)"
qvm-run -p -u root fedora-44-xfce 'rpm -q qubes-core-agent qubes-core-agent-networking qubes-gui-agent qubes-core-qrexec-vm qubes-utils-libs systemd' < /dev/null
qvm-run -p -u root debian-13-xfce 'dpkg-query -W qubes-core-agent qubes-core-agent-networking qubes-gui-agent qubes-core-qrexec systemd' < /dev/null
for t in whonix-gateway-18 whonix-workstation-18; do
    echo "$t: $(rpm -q qubes-template-$t 2>&1) os-version=$(qvm-features $t os-version 2>&1)"
done
qvm-shutdown --wait fedora-44-xfce debian-13-xfce
echo "UPDATE_DONE $(date -u +%FT%TZ)"
