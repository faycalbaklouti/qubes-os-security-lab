#!/bin/bash
set -u
echo "## TAG=VU-01-PREP-R42 date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
uname -r
rpm -q lvm2 qubes-core-dom0 qubes-release
echo "## fix com1 console in grub (lab transport only)"
sed -i 's/ console=none / /' /etc/default/grub
grub2-mkconfig -o /boot/grub2/grub.cfg 2>&1 | tail -2
grep '^GRUB_CMDLINE_XEN_DEFAULT' /etc/default/grub

echo "## enable QSB-078 config (b): ephemeral_volatile=True on vm-pool"
qvm-pool set vm-pool -o ephemeral_volatile=True
qvm-pool info vm-pool | grep -E '^(name|driver|ephemeral_volatile|volume_group|thin_pool)'

echo "## nested lab transport setup (sys-net PVH, qrexec_timeout 600, eth0 sg off)"
qvm-shutdown --wait sys-firewall sys-net sys-usb 2>/dev/null || true
qvm-prefs sys-net virt_mode pvh
for q in sys-net sys-firewall sys-usb; do
  qvm-check -q "$q" 2>/dev/null && qvm-prefs "$q" qrexec_timeout 600
done
timeout 600 qvm-start sys-net
timeout 120 qvm-run -p -u root sys-net 'mkdir -p /rw/ver /rw/config && cat > /rw/ver/pv.img && sha256sum /rw/ver/pv.img' < /root/ver/pv-ver-guestvg.img
timeout 120 qvm-run -p -u root sys-net 'cat > /rw/config/rc.local <<EOF
#!/bin/bash
ethtool -K eth0 sg off 2>/dev/null || true
swapoff -a 2>/dev/null || true
if [ -f /rw/ver/pv.img ]; then
  dd if=/rw/ver/pv.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo "ver: guest PV written to xvdc" > /dev/kmsg
fi
EOF
chmod +x /rw/config/rc.local
/rw/config/rc.local'

timeout 600 qvm-start --skip-if-running sys-firewall sys-usb 2>&1
echo "## test HTTPS from sys-firewall"
timeout 120 qvm-run -p -u root sys-firewall 'curl -sS -o /dev/null -w "%{http_code}\n" https://yum.qubes-os.org/r4.3/current/dom0/fc41/repodata/repomd.xml'
echo "## R4.2.4 control: Qubes lvm2-2.03.09 default global_filter hides sys-net @crypt"
rpm -q lvm2
echo "-- default pvs --"
pvs --nohints -o pv_name,vg_name,pv_uuid 2>&1
echo "-- unfiltered pvs (proves sys-net PV is present on @crypt) --"
pvs --nohints --config 'devices/global_filter=["a|.*|"]' -o pv_name,vg_name,pv_uuid 2>&1
echo "## install xinput if missing so qubes-dist-upgrade RPM installs cleanly"
rpm -q xinput >/dev/null 2>&1 || qubes-dom0-update -y xinput 2>&1 | tail -10
rpm -q xinput
echo "VU-01-PREP-R42 DONE"
