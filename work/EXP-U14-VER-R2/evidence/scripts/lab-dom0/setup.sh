#!/bin/bash
# setup3.sh: lab-only preparation of the private lab exp-u14-r2 for the EXP-U14-VER-R2 re-run.
# Runs as root in the lab's dom0. Nothing here is a Qubes finding.
D=/root/completion-20261212/EXP-U14-VER-R2; U=/home/user/exp-u14-r2; S=/home/user/exp-u14-r2-shots
mkdir -p $D/re /etc/lightdm/lightdm.conf.d $S; chown -R user:user $U $S
{
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; uname -r; xl info | grep -E "xen_version|xen_extra"
rpm -q qubes-desktop-linux-manager qubes-manager qubes-core-dom0 python3-qubesadmin qubes-core-qrexec-dom0
echo "\$ rpm -V qubes-desktop-linux-manager qubes-manager"; rpm -V qubes-desktop-linux-manager qubes-manager && echo "  (no differences)"
for r in $D/official/*.rpm; do echo "\$ rpm -K $(basename $r)"; rpm -K $r | sed 's/^.*\//  /'; done
echo "xdotool: $(which xdotool 2>&1)"
cat > /etc/lightdm/lightdm.conf.d/50-e2e-exp-u14-r2-autologin.conf <<'EOF'
# lab-only (lane EXP-U14-VER-R2): autologin so GUI tests run in a real XFCE session
[Seat:*]
autologin-user=user
autologin-session=xfce
EOF
systemctl restart lightdm
cat > $D/u.sh <<'EOF'
#!/bin/bash
# run a command inside the user's XFCE session (lab lane EXP-U14-VER-R2)
exec runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000 HOME=/home/user "$@"
EOF
chmod +x $D/u.sh
mk() { qvm-check -q $1 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property memory=400 --property maxmem=400 --property qrexec_timeout=600 $1; }
for q in e2e-u14-a e2e-u14-b e2e-u14-c e2e-u14-back e2e-u14-back2; do mk $q; done
qvm-check -q e2e-u14-hvm 2>/dev/null || qvm-create --class StandaloneVM --label gray --property virt_mode=hvm --property kernel= --property netvm= e2e-u14-hvm
echo "## lab-only: remove the Whonix qubes, so this lab matches an install without Whonix (update proxy case)"
for q in anon-whonix whonix-workstation-18-dvm sys-whonix whonix-workstation-18 whonix-gateway-18; do
  qvm-check -q $q 2>/dev/null || continue
  qvm-kill $q 2>/dev/null
  echo "\$ qvm-remove -f $q"; qvm-remove -f $q 2>&1 | sed 's/^/  /'
done
echo "qubes tagged anon-gateway or whonix-updatevm: [$(qvm-ls --raw-list --tags anon-gateway --tags whonix-updatevm | tr '\n' ' ')]"
qvm-start e2e-u14-back e2e-u14-back2 2>&1 | sed 's/^/  /'
qvm-run -u root -p e2e-u14-back 'for i in 1 2 3; do truncate -s 16M /tmp/d$i.img; done; losetup /dev/loop0 /tmp/d1.img; losetup /dev/loop1 /tmp/d2.img; losetup /dev/loop2 /tmp/d3.img; losetup -a' < /dev/null
qvm-run -u root -p e2e-u14-back2 'truncate -s 16M /tmp/x1.img; ls -la /tmp/x1.img' < /dev/null
sleep 25
echo "## lab-only: no blanking, no locker during GUI tests"
$D/u.sh xset s off; $D/u.sh xset s noblank; $D/u.sh xset -dpms
$D/u.sh xfconf-query -c xfce4-screensaver -p /saver/enabled -n -t bool -s false
$D/u.sh xfconf-query -c xfce4-screensaver -p /lock/enabled -n -t bool -s false
$D/u.sh xfconf-query -c xfce4-power-manager -p /xfce4-power-manager/dpms-enabled -n -t bool -s false
$D/u.sh xdotool mousemove 640 400 mousemove 660 420 key shift
loginctl list-sessions --no-legend; pgrep -af "/usr/bin/qui-" | cut -c1-70
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE | tr '\n' ' '; echo
echo "## block devices"; qvm-device block list
echo "## pci devices"; qvm-device pci list | cut -c1-110
free -m | sed -n 2p; xl info | grep -E "free_memory|total_memory"
} > $D/setup3.log 2>&1
echo SETUP_DONE > $D/setup3.stage
