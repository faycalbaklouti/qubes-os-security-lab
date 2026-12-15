echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
getent passwd | awk -F: '$3>=1000 && $3<60000 {print $1, $3, $6, $7}'
rpm -q xdotool xinput xorg-x11-server-utils python3-xlib xautomation xwd ImageMagick xrandr xset 2>&1 | grep -v "not installed" ; for b in xdotool xinput xrandr xset xwd import xte; do printf "%s=%s\n" $b "$(command -v $b)"; done
export DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0
timeout 10 xrandr 2>&1 | head -8
timeout 10 xinput list 2>&1 | head -20
cat /etc/lightdm/lightdm.conf 2>/dev/null | grep -v "^#" | grep -v "^$" | head -30; ls /etc/lightdm/lightdm.conf.d/ 2>&1
grep -E "^(GRUB_CMDLINE|.*hide_all_usb)" /etc/default/grub 2>/dev/null | head -3; lsmod | grep -E "virtio_input|evdev" | head
