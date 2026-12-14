#!/bin/bash
# setup-lab2.sh: lab-only preparation in the shared lab host lab2 for lane EXP-U14-VER-R2 (runs as root in its dom0).
# Uses the XFCE session that is already logged in; creates only this lane's e2e-u14-* qubes.
D=/root/completion-20261212/EXP-U14-VER-R2; U=/home/user/exp-u14-r2; S=/home/user/exp-u14-r2-shots
mkdir -p $D/re $S; chown -R user:user $U $S
cat > $D/u.sh <<'EOF'
#!/bin/bash
exec runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000 HOME=/home/user "$@"
EOF
chmod +x $D/u.sh
{
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; uname -r; xl info | grep -E "xen_version|xen_extra"
rpm -q qubes-desktop-linux-manager qubes-manager qubes-core-dom0 python3-qubesadmin qubes-core-qrexec-dom0
echo "\$ rpm -V qubes-desktop-linux-manager qubes-manager"; rpm -V qubes-desktop-linux-manager qubes-manager && echo "  (no differences)"
for r in $D/official/*.rpm; do echo "\$ rpm -K $(basename $r)"; rpm -K $r | sed 's/^.*\//  /'; done
echo "KSM in this dom0: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 'not available')"
mk() { qvm-check -q $1 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property memory=400 --property maxmem=400 --property qrexec_timeout=600 $1; }
for q in e2e-u14-a e2e-u14-c e2e-u14-back; do mk $q; done
qvm-check -q e2e-u14-hvm 2>/dev/null || qvm-create --class StandaloneVM --label gray --property virt_mode=hvm --property kernel= --property netvm= e2e-u14-hvm
qvm-start e2e-u14-back 2>&1 | sed 's/^/  /'
qvm-run -u root -p e2e-u14-back 'truncate -s 16M /tmp/d1.img; losetup /dev/loop0 /tmp/d1.img; losetup -a' < /dev/null
sleep 15
echo "## lab-only: no display power saving during the GUI tests (restored at the end)"
$D/u.sh xset s off; $D/u.sh xset s noblank; $D/u.sh xset -dpms; $D/u.sh xset dpms force on
$D/u.sh xdotool mousemove 640 400 mousemove 660 420
loginctl list-sessions --no-legend; pgrep -af "/usr/bin/qui-" | cut -c1-70
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE | grep -v "^disp" | tr '\n' ' '; echo
echo "## block devices"; qvm-device block list
echo "## pci devices"; qvm-device pci list | cut -c1-110
xl info | grep -E "free_memory|total_memory"
} > $D/setup.log 2>&1
echo SETUP_DONE >> $D/setup.log
