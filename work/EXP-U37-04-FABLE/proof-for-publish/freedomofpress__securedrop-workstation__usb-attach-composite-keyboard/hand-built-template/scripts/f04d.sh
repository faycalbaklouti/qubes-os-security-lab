#!/bin/bash
K=/root/proof
L=$K/logs
P=$L/ALL.progress
exec >>"$L/f04d.log" 2>&1
echo "===== f04d $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "START f04d $(date -u +%FT%TZ)" >> "$P"
RPM=$K/tpl/qubes-template-debian-13-minimal-4.3.0-202607181310.noarch.rpm
sha256sum "$RPM"
qvm-template info debian-13-minimal >/dev/null 2>&1 || timeout 3600 qvm-template install "$RPM"
qvm-template info debian-13-minimal | grep -E "^(Name|Version|Release|Build|Reponame)" || true
echo "TEMPLATE_INSTALLED $(date -u +%FT%TZ)" >> "$P"
qvm-check -q sd-base-recipe 2>/dev/null || qvm-clone debian-13-minimal sd-base-recipe
qvm-prefs sd-base-recipe qrexec_timeout 900
qvm-prefs sd-base-recipe memory 800
qvm-prefs sd-base-recipe maxmem 1500
echo "--- shipped state of the clone"
timeout 1200 qvm-run -p -u root sd-base-recipe 'passwd -S user; passwd -S root; dpkg-query -W qubes-core-agent qubes-core-agent-passwordless-root qubes-usb-proxy 2>&1; systemctl is-enabled getty@tty1'
echo "--- SecureDrop provisioning steps of sd-base-template-packages.sls (fpf-apt-repo.sls, then the package installs)"
timeout 300 qvm-run -p -u root sd-base-recipe 'cat > /etc/apt/sources.list.d/apt_freedom_press.sources' < "$K/apt_freedom_press.sources"
timeout 3600 qvm-run -p -u root sd-base-recipe 'export DEBIAN_FRONTEND=noninteractive; apt-get update --allow-releaseinfo-change 2>&1 | tail -3; apt-get autoremove -y 2>&1 | tail -1; apt-get -y -o Dpkg::Options::=--force-confold dist-upgrade 2>&1 | grep -E "^(Setting up|Unpacking) qubes-core-agent |upgraded,|^E:"; echo "after dist-upgrade: $(passwd -S user)"; apt-get -y -o Dpkg::Options::=--force-confold install qubes-vm-recommended securedrop-workstation-config 2>&1 | grep -E "upgraded,|^E:|passwordless|usb-proxy"'
echo "RECIPE_DONE $(date -u +%FT%TZ)" >> "$P"
echo "--- state after the recipe"
timeout 600 qvm-run -p -u root sd-base-recipe 'passwd -S user; passwd -S root; dpkg-query -W qubes-core-agent qubes-core-agent-passwordless-root qubes-usb-proxy securedrop-workstation-config 2>&1; systemctl is-enabled getty@tty1; grep -h pam_unix /etc/pam.d/common-auth; sudo -l -U user 2>&1 | grep -i "NOPASSWD: ALL" | head -2'
qvm-shutdown --wait --timeout 600 sd-base-recipe
echo "--- switch sd-devices to the rebuilt template (lab: stock Qubes VM kernel, SecureDrop's grsec kernel not booted)"
qvm-shutdown --wait --timeout 600 sd-devices
qvm-prefs sd-devices-dvm template sd-base-recipe
echo "sd-devices-dvm template=$(qvm-prefs sd-devices-dvm template) kernel=$(qvm-prefs sd-devices kernel)"
echo "--- re-plug the test device in sys-usb (unbind/bind the gadget) so the daemon attaches it again"
since=$(date '+%F %T')
timeout 300 qvm-run -p -u root sys-usb 'G=/sys/kernel/config/usb_gadget/test; echo "" > $G/UDC; sleep 3; echo dummy_udc.0 > $G/UDC; sleep 3; cat $G/UDC'
for i in $(seq 1 120); do
  row=$(qvm-device usb list 2>/dev/null | grep "Composite Gadget")
  case "$row" in *sd-devices*) echo "$(date -u +%T) $row"; break ;; esac
  sleep 10
done
journalctl --since "$since" --no-pager -o short-iso | grep -E "securedrop-usb-attach|qubes.USB" | tail -6
timeout 600 qvm-run -p -u root sd-devices 'uname -r; passwd -S user; grep -B1 -A6 TEST /proc/bus/input/devices | grep -E "N:|H:"; echo "getty@tty1: $(systemctl is-active getty@tty1)"; python3 - <<EOF
import fcntl, glob, struct
for p in glob.glob("/sys/class/input/event*/device/name"):
    if "TEST" in open(p).read():
        dev = "/dev/input/" + p.split("/")[4]
        with open(dev, "rb") as fd:
            fcntl.ioctl(fd, 0x40084503, struct.pack("II", 3000, 1000))
            print(dev, "lab adjustment: autorepeat delay/period", struct.unpack("II", fcntl.ioctl(fd, 0x80084503, bytes(8))))
EOF
systemctl restart getty@tty1; sleep 3; ls -la /tmp/test-kbd-* 2>&1'
echo "--- typing from the device in sys-usb"
timeout 900 qvm-run -p -u root sys-usb 'python3 - user "id >/tmp/test-kbd-user.txt" "sudo -n id >/tmp/test-kbd-sudo.txt"' < "$K/hidtype2.py"
sleep 15
echo "--- sd-devices after typing"
timeout 600 qvm-run -p -u root sd-devices 'for f in /tmp/test-kbd-*.txt; do echo "$f: $(cat "$f")"; done; who; journalctl --since "-15min" --no-pager -o short-iso | grep -E "login\[|sudo\[" | tail -8'
echo "STAGE_DONE f04d $(date -u +%FT%TZ)"
echo "F04D_DONE $(date -u +%FT%TZ)" >> "$P"
