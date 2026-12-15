#!/bin/bash
set -u
echo "## TAG=VU-12-FACTS $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r; xl info 2>/dev/null | grep -E '^xen_version' | tr -s ' '
rpm -q qubes-dist-upgrade qubes-core-dom0 qubes-core-dom0-linux qubes-utils lvm2 systemd-udev | paste -sd' '
echo "## dom0 kernel packages installed"
rpm -qa 'kernel*' | sort | paste -sd' '
ls /boot | grep -E '^vmlinuz' | paste -sd' '
echo "## dom0 kernel 6.18 in the dnf logs of the upgrade"
grep -ahE 'kernel-(1000:)?6\.18[^ ]*' /var/log/dnf5.log* 2>/dev/null | grep -aviE 'kernel-(devel|modules|qubes-vm|headers)' | grep -aoE '(Installing|Upgrading|Skipping|Cannot|cannot|Problem|Error|Failed|failed|conflict|nothing provides|not installable)[^|]{0,160}' | sort | uniq -c | sort -rn | head -8
echo "## what the upgrade log says about the kernel package"
grep -aE 'kernel-1000:6\.18|kernel-6\.18' /var/log/qubes-dist-upgrade.log 2>/dev/null | tr '\r' '\n' | grep -avE 'devel|modules|qubes-vm' | sed 's/^ *//' | cut -c1-140 | sort | uniq -c | sort -rn | head -6
echo "## lvm.conf"
ls -la /etc/lvm/lvm.conf*; lvmconfig --typeconfig current devices/global_filter 2>&1 | paste -sd' '
echo "## devices file"
grep -E '^IDTYPE=' /etc/lvm/devices/system.devices | sed -E 's/ DEVNAME=[^ ]+//'
echo "## pool"
qvm-pool info vm-pool | grep -E '^(driver|ephemeral_volatile|volume_group|thin_pool)' | paste -sd' '
echo "## sys-net persistence used as the stand-in for a compromised sys-net"
timeout 60 qvm-run -p -u root sys-net 'cat /rw/config/rc.local; ls -la /rw/ver/; sha256sum /rw/ver/pv.img' 2>&1
echo "## qubes left from the tests"
qvm-ls --raw-list | grep '^e2e-' | paste -sd' '
echo "VU-12 DONE"
