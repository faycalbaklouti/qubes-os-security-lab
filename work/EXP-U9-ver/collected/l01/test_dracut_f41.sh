#!/bin/bash
set -euo pipefail
dnf install -y -q dracut lvm2 systemd-udev kmod cpio gzip xz findutils >/dev/null
rpm -q dracut lvm2

mkdir -p /usr/lib/dracut/modules.d/90qubes-udev /usr/lib/udev/rules.d /etc/lvm/devices
chmod 0700 /etc/lvm/devices
touch /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules \
      /usr/lib/udev/rules.d/12-qubes-ignore-lvm-devices.rules \
      /usr/lib/udev/rules.d/99z-qubes-mark-ready.rules
cat > /etc/lvm/devices/system.devices << "SYSDEV"
# LVM uses devices listed in this file.
VERSION=1.1.5
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e DEVNAME=/dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e PVID=s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL
SYSDEV
chmod 0600 /etc/lvm/devices/system.devices

echo "=== 1. Stock 90qubes-udev/module-setup.sh (hostonly) ==="
cat > /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh << "MOD"
#!/bin/bash --
check () { :; }
install () {
    inst /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
    inst /usr/lib/udev/rules.d/12-qubes-ignore-lvm-devices.rules
    inst /usr/lib/udev/rules.d/99z-qubes-mark-ready.rules
}
MOD
chmod 0755 /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
dracut --force --no-kernel --hostonly --modules "base qubes-udev" /tmp/stock.img
echo "stock system.devices entries: $(lsinitrd /tmp/stock.img | grep -c system.devices || true)"

echo "=== 2. Patched 90qubes-udev/module-setup.sh (hostonly) ==="
cat > /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh << "MOD"
#!/bin/bash --
check () { :; }
install () {
    inst /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
    inst /usr/lib/udev/rules.d/12-qubes-ignore-lvm-devices.rules
    inst /usr/lib/udev/rules.d/99z-qubes-mark-ready.rules
    if [[ $hostonly ]] && [[ -r "$dracutsysrootdir/etc/lvm/devices/system.devices" ]]; then
        inst_simple -H /etc/lvm/devices/system.devices
    fi
}
MOD
chmod 0755 /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
dracut --force --no-kernel --hostonly --modules "base qubes-udev" /tmp/patched-hostonly.img
echo "patched-hostonly system.devices entries: $(lsinitrd /tmp/patched-hostonly.img | grep -c system.devices || true)"
lsinitrd /tmp/patched-hostonly.img -f etc/lvm/devices/system.devices

echo "=== 3. Regression: Patched 90qubes-udev/module-setup.sh (--no-hostonly) ==="
dracut --force --no-kernel --no-hostonly --modules "base qubes-udev" /tmp/patched-nohostonly.img
echo "patched-nohostonly system.devices entries: $(lsinitrd /tmp/patched-nohostonly.img | grep -c system.devices || true)"

echo "=== 4. Regression: Non-root dracut build with 0700 /etc/lvm/devices (qubes-issues#8206) ==="
useradd -m builder
su - builder -c "dracut --force --no-kernel --hostonly --modules \"base qubes-udev\" /tmp/nonroot.img"
echo "nonroot exit=0, system.devices entries: $(lsinitrd /tmp/nonroot.img | grep -c system.devices || true)"
