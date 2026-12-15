set -e
hostname; cat /proc/sys/kernel/random/boot_id
D=/root/e2e/jq15-u9
rm -rf $D; mkdir -p $D
cp -a /usr/lib/dracut $D/dracut
cd $D/dracut/modules.d/90qubes-udev
cat > /root/e2e/jq15-u9/ins.txt <<'INS'
    if [[ $hostonly ]] && [[ -r "$dracutsysrootdir/etc/lvm/devices/system.devices" ]]; then
        inst_simple -H /etc/lvm/devices/system.devices
    fi
INS
sed -i '/99z-qubes-mark-ready.rules$/r /root/e2e/jq15-u9/ins.txt' module-setup.sh
diff -u /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh module-setup.sh || true
cat module-setup.sh
rpm -V qubes-core-dom0-linux dracut && echo "rpm -V clean (system files untouched)"
cd $D
echo "+ dracutbasedir=$D/dracut dracut --kver 6.18.66-2.qubes.fc41.x86_64 $D/initramfs-patched.img"
dracutbasedir=$D/dracut dracut --kver 6.18.66-2.qubes.fc41.x86_64 $D/initramfs-patched.img 2>&1 | tail -5
echo "== stock /boot initramfs etc/lvm:"; lsinitrd /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img | grep etc/lvm
echo "== patched etc/lvm:"; lsinitrd $D/initramfs-patched.img | grep etc/lvm
lsinitrd -f etc/lvm/devices/system.devices $D/initramfs-patched.img
echo "== cmdline.d:"; lsinitrd -f etc/cmdline.d/90lvm.conf $D/initramfs-patched.img; lsinitrd $D/initramfs-patched.img | grep -c . 
echo "== content diff (file lists):"
diff <(lsinitrd /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img | awk '{print $NF}' | sort) <(lsinitrd $D/initramfs-patched.img | awk '{print $NF}' | sort) || true
sha256sum $D/initramfs-patched.img /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img
