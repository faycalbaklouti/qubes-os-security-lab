#!/bin/bash
# K1a end-to-end test of nil0x42/qubes-screenshooter in a real Qubes OS 4.3 dom0 (Xfce).
# Run as root under: flock /root/e2e/LOCK bash ss-run.sh
set -u
D=/root/e2e/K1a; SS=$D/ss; W=/var/tmp/k1a-ss; O=$W/out; Q=e2e-k1a-shot
DNF="dnf -y -q --disablerepo=* --repofrompath=k1a41,$D/repo41 --setopt=k1a41.gpgcheck=1"
ENV="XAUTHORITY=/run/lightdm/user/xauthority DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000 HOME=/home/user PATH=/usr/local/bin:/usr/bin:/bin"
say() { echo; echo "### $*"; }
rm -rf $W; mkdir -p $O; cp $SS/shot.sh $SS/../grab.sh $W/; chown -R user: $W
rpm -qa | sort > $SS/rpm-qa.before.txt
touch $W/events.log; chown user: $W/events.log
ev() { echo "$(date +%s.%N) $*" >> $W/events.log; }
test -e /opt/qubes-screenshooter && { echo "ERROR /opt/qubes-screenshooter exists"; exit 1; }
say environment
date -u; cat /etc/qubes-release; rpm -q xfce4-screenshooter xfwm4 xfce4-notifyd zenity perl-interpreter GraphicsMagick xwininfo ImageMagick
qvm-check -q $Q 2>/dev/null || { qvm-create -q --class AppVM --template e2e-k1a-tpl --label purple $Q; qvm-prefs $Q netvm ""; }
qvm-start -q --skip-if-running $Q
qvm-run -q -p $Q 'command -v ristretto'
runuser -u user -- env $ENV bash -c "nohup bash $W/grab.sh $W/frames >/dev/null 2>&1 &"
qvm-run -q $Q "xterm -T 'K1A TEST WINDOW' -geometry 60x12+250+200 -bg white -fg black -e sh -c 'echo screenshot test window; sleep 100000'" &
sleep 8
run_state() { # <state>
  for v in stock patched; do
    rm -rf /opt/qubes-screenshooter; mkdir -p /opt/qubes-screenshooter; cp $SS/$v/* /opt/qubes-screenshooter/
    ev "title: $1, $v scripts"
    say "$1 / $v scripts ($(sha256sum /opt/qubes-screenshooter/send-screenshot-to-active-vm | cut -c1-12))"
    echo "mogrify: $(command -v mogrify || echo absent)   xwininfo: $(command -v xwininfo || echo absent)"
    runuser -u user -- env $ENV bash $W/shot.sh "$1-$v"
  done
}
ev "title: dom0: dnf install xwininfo ImageMagick"; say "state A: README dependencies installed (xwininfo + ImageMagick from Fedora 41)"
$DNF install xwininfo ImageMagick || exit 1
rpm -q xwininfo ImageMagick
run_state A-all-installed
ev "title: dom0: dnf remove xwininfo"; say "state B: xwininfo missing"
dnf -y -q --disablerepo='*' remove xwininfo
run_state B-no-xwininfo
ev "title: dom0: dnf install xwininfo, dnf remove ImageMagick"; say "state C: ImageMagick missing"
$DNF install xwininfo || exit 1
dnf -y -q --disablerepo='*' remove ImageMagick
rpm -q xwininfo ImageMagick
run_state C-no-imagemagick
touch $W/frames/STOP; sleep 2; echo "video frames: $(ls $W/frames | grep -c png)"
say "restore dom0"
rm -rf /opt/qubes-screenshooter
dnf -y -q --disablerepo='*' remove xwininfo ImageMagick 2>&1 | tail -2
rpm -qa | sort > $SS/rpm-qa.after.txt
diff $SS/rpm-qa.before.txt $SS/rpm-qa.after.txt && echo "rpm -qa: identical to the state at the start of this run"
rm -rf $SS/out $SS/frames; cp -a $O $SS/out; cp -a $W/frames $SS/frames; cp $W/events.log $SS/events.log; rm -rf $W
ls /opt | diff $D/base/opt.ls - && echo "/opt: identical to the state before the test"
qvm-run -q $Q 'pkill xterm'
