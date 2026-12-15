#!/bin/bash
# K1a end-to-end test of codewhitesec/qubes-keepass on Qubes OS 4.3 (Xfce/xfwm4).
# Run as root in dom0 under: flock /root/e2e/LOCK bash kp-run.sh
set -u
K=/root/e2e/K1a/kp; W=/var/tmp/k1a-kp; VAULT=e2e-k1a-kpvault; APP=e2e-k1a-kpapp
ENV="XAUTHORITY=/run/lightdm/user/xauthority DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000 HOME=/home/user PATH=/usr/local/bin:/usr/bin:/bin"
say() { echo; echo "### $*"; }
rm -rf $W; mkdir -p $W/out
for v in stock patched; do mkdir -p $W/$v; sed "s/^VAULT='vault'/VAULT='$VAULT'/" $K/$v/qubes-keepass-dom0.sh > $W/$v/qubes-keepass-dom0.sh; chmod 755 $W/$v/qubes-keepass-dom0.sh; done
cp $K/kp-shot.sh $K/../grab.sh $W/; touch $W/events.log; chown -R user: $W
say environment
date -u; cat /etc/qubes-release; rpm -q xfwm4 xprop xdotool
echo "window manager: $(pgrep -a xfwm4 | head -1)"; command -v i3 || echo "i3: not installed in this dom0"
echo "policy: $(grep QubesKeepass /etc/qubes/policy.d/29-e2e-k1a.policy)"
qvm-run -q -p $VAULT 'echo "vault: $(rpm -q keepassxc rofi python3-gobject | tr "\n" " ") secret service owner: $(busctl --user status org.freedesktop.secrets 2>/dev/null | grep ^Comm=)"'
qvm-run -q -p $APP 'echo "app: $(rpm -q xclip) service: $(cat /usr/local/etc/qubes-rpc/custom.QubesKeepass | tail -1)"'
say "vault: (re)start KeePassXC with the test database unlocked, auto-lock off"
qvm-run -q -p $VAULT 'bash -s' <<'S'
pkill -x keepassxc; sleep 2
# README: gnome-keyring must not be the Secret Service provider. On this
# Fedora 44 template it runs as a systemd user unit (also D-Bus activated),
# so it is stopped and masked for the session instead of hiding its autostart.
systemctl --user mask --now gnome-keyring-daemon.service gnome-keyring-daemon.socket >/dev/null 2>&1
pkill -f gnome-keyring-daemon; sleep 1
cat > ~/.config/keepassxc/keepassxc.ini <<'I'
[General]
ConfigVersion=2
UpdateCheckMessageShown=true

[FdoSecrets]
Enabled=true
ShowNotification=false
ConfirmAccessItem=false

[Security]
LockDatabaseIdle=false
LockDatabaseScreenLock=false
LockDatabaseMinimize=false

[GUI]
MinimizeOnStartup=true
I
(echo k1a-db-password | setsid nohup keepassxc --pw-stdin /home/user/k1a.kdbx >/tmp/kp.log 2>&1 &)
sleep 12
echo "secret service owner: $(busctl --user status org.freedesktop.secrets 2>/dev/null | grep ^Comm=)"
echo "entries exposed through the Secret Service: $(secret-tool search --all Title 'Test Login' 2>/dev/null | grep -c '^label')"
S
diff $K/stock/qubes-keepass-dom0.sh $K/patched/qubes-keepass-dom0.sh
qvm-run -q $APP "xterm -T 'K1A KP APP' -geometry 60x10+150+420 -bg white -fg black -e sh -c 'echo app qube window; sleep 100000'" &
sleep 6
runuser -u user -- env $ENV bash -c "nohup bash $W/grab.sh $W/frames >/dev/null 2>&1 &"
for v in stock patched; do
  say "$v qubes-keepass-dom0.sh"
  runuser -u user -- env $ENV bash $W/kp-shot.sh $v
done
touch $W/frames/STOP; sleep 2; echo "video frames: $(ls $W/frames | grep -c png)"
qvm-run -q $APP 'pkill xterm'
rm -rf $K/out $K/frames; cp -a $W/out $K/out; cp -a $W/frames $K/frames; cp $W/events.log $K/events.log; rm -rf $W
