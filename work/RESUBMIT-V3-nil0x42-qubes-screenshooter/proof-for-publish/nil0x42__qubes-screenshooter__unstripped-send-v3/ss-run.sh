#!/bin/bash
# End-to-end run of nil0x42/qubes-screenshooter in a real Qubes OS 4.3 dom0 (Xfce).
# Run as root: flock /root/e2e/LOCK flock /root/e2e/LOCK.display bash ss-run.sh
set -u
D=/root/e2e/RV3SS; W=/var/tmp/rv3ss; O=$W/out; Q=e2e-rv3ss-shot
ENV="XAUTHORITY=/run/lightdm/user/xauthority DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000 HOME=/home/user PATH=/usr/local/bin:/usr/bin:/bin"
say() { echo; echo "### $*"; }
rpmset() { ls $D/repo41/$1*.rpm; }
rm -rf $W; mkdir -p $O; cp $D/shot.sh $W/; chown -R user: $W
test -e /opt/qubes-screenshooter && { echo "ERROR /opt/qubes-screenshooter exists"; exit 1; }
rpm -qa | sort > $D/rpm-qa.before.txt
ls /opt > $D/opt.before.txt
say environment
date -u; cat /etc/qubes-release; cat /sys/kernel/mm/ksm/run
rpm -q xfce4-screenshooter xfwm4 xfce4-notifyd zenity perl-interpreter GraphicsMagick xwininfo ImageMagick
say "package signatures (Fedora 41 key in dom0)"
rpm -K $D/repo41/*.rpm
sha256sum $D/arms/*/*
qvm-check -q $Q 2>/dev/null || { qvm-create -q --class AppVM --template fedora-44-xfce --label purple $Q; qvm-prefs $Q netvm ""; }
qvm-start -q --skip-if-running $Q
qvm-run -q -p $Q 'command -v ristretto xclip'
qvm-run -q $Q "xterm -T 'SCREENSHOT TEST WINDOW' -geometry 60x12+250+200 -bg white -fg black -e sh -c 'echo screenshot test window; sleep 100000'" &
sleep 10
run_state() { # <state>
  for v in stock patched reverted; do
    rm -rf /opt/qubes-screenshooter; mkdir -p /opt/qubes-screenshooter; cp $D/arms/$v/* /opt/qubes-screenshooter/
    say "$1 / $v scripts ($(cat $D/arms/$v.ref))"
    echo "mogrify: $(command -v mogrify || echo absent)   xwininfo: $(command -v xwininfo || echo absent)"
    runuser -u user -- env $ENV bash $W/shot.sh "$1-$v"
  done
}
say "state A: README dependencies installed (xwininfo + ImageMagick from Fedora 41)"
dnf -y -q --disablerepo='*' install $D/repo41/*.rpm || exit 1
rpm -q xwininfo ImageMagick
run_state A-all-installed
say "state B: xwininfo missing"
dnf -y -q --disablerepo='*' remove xwininfo
run_state B-no-xwininfo
say "state C: ImageMagick missing"
dnf -y -q --disablerepo='*' install $(rpmset xwininfo) || exit 1
dnf -y -q --disablerepo='*' remove ImageMagick
rpm -q xwininfo ImageMagick
run_state C-no-imagemagick
say "restore dom0"
rm -rf /opt/qubes-screenshooter
rpm -qa | sort > $D/rpm-qa.now.txt
ADDED=$(comm -13 $D/rpm-qa.before.txt $D/rpm-qa.now.txt)
[ -n "$ADDED" ] && dnf -y -q --disablerepo='*' remove $ADDED 2>&1 | tail -2
rpm -qa | sort > $D/rpm-qa.after.txt
diff $D/rpm-qa.before.txt $D/rpm-qa.after.txt && echo "rpm -qa: identical to the state at the start of this run"
ls /opt | diff $D/opt.before.txt - && echo "/opt: identical to the state before the test"
rm -rf $D/out; cp -a $O $D/out; rm -rf $W
qvm-kill -q $Q; qvm-remove -f -q $Q && echo "test qube removed"
