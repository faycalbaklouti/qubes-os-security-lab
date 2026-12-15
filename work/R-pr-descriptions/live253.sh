#!/bin/bash
# Lane R: live run of the udev rule from QubesOS/qubes-core-admin-linux#253
# (system-config/50-qubes-xen-gntalloc.rules at PR head 6b501059a268).
# Installs the rule temporarily, triggers the module add event the way
# systemd-udev-trigger does at boot, then removes the rule and restores the limit.
L=/sys/module/xen_gntalloc/parameters/limit
R=/usr/lib/udev/rules.d/50-qubes-xen-gntalloc.rules
step() { echo; echo "\$ $*"; "$@" 2>&1; echo "[rc=$?]"; }

echo "== versions"
step uname -r
step rpm -q qubes-core-dom0-linux systemd kmod
step cat /proc/xen/capabilities

echo "== state before"
ORIG=$(cat $L)
step cat $L
step cat /sys/module/xen_gntalloc/refcnt
step ls -l $R
step sh -c "grep -rn gntalloc /etc/udev/rules.d /usr/lib/udev/rules.d /etc/modprobe.d /usr/lib/modprobe.d /run/udev/rules.d 2>/dev/null; true"
step sh -c "lsinitrd /boot/initramfs-\$(uname -r).img 2>/dev/null | grep -E 'xen-gntalloc|modules-load.d/xen.conf|gntalloc.rules|gntalloc.conf'"
step sh -c "systemctl cat systemd-udev-trigger.service | grep ExecStart"
step sh -c "udevadm trigger --dry-run --verbose --type=all --action=add --subsystem-match=module | grep -x /sys/module/xen_gntalloc"
step udevadm info -q property -p /module/xen_gntalloc

if [ -e $R ]; then echo "ABORT: $R already exists"; exit 1; fi

echo "== install the PR's rule file (temporary)"
printf '%s\n' \
'# Apply the raised limit when xen_gntalloc was already loaded in an older' \
'# initramfs with the kernel'"'"'s 1024-page default, without overriding custom' \
'# /etc/modprobe.d settings.' \
'ACTION=="add", SUBSYSTEM=="module", KERNEL=="xen_gntalloc", ATTR{parameters/limit}=="1024", ATTR{parameters/limit}="65536"' > $R
step sha256sum $R
step udevadm verify $R
step udevadm control --reload

echo "== case 1: limit at the 1024 default, add event (as coldplug at boot)"
echo 1024 > $L
step cat $L
step udevadm trigger --verbose --action=add --settle /sys/module/xen_gntalloc
step cat $L

echo "== case 2: admin-set custom limit 2048 must be kept"
echo 2048 > $L
step cat $L
step udevadm trigger --verbose --action=add --settle /sys/module/xen_gntalloc
step cat $L

echo "== case 3: change event must not touch it (rule is add-only)"
echo 1024 > $L
step udevadm trigger --verbose --action=change --settle /sys/module/xen_gntalloc
step cat $L

echo "== cleanup: remove rule, reload, restore original limit ($ORIG)"
rm -f $R
step udevadm control --reload
echo "$ORIG" > $L
step ls -l $R
step cat $L
