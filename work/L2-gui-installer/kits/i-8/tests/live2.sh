set -u
V=l2-fwtest
W=/tmp/l2fw
R=/root/completion-20261212/l2
rm -rf $W; mkdir -p $W/out $R
cat > $W/fwcap.py
echo "== versions"; rpm -q qubes-manager python3-qubesadmin qubes-core-dom0
qvm-check -q $V 2>/dev/null && { echo "$V already exists, abort"; exit 1; }
qvm-create -q --class AppVM --label red $V || exit 1
echo "created $V (template $(qvm-prefs $V template)), not started"
cp /run/lightdm/root/:0 $W/xauth; chown -R user: $W; chmod 600 $W/xauth
echo "== screen locker/saver processes:"; pgrep -a -f 'screensaver|light-locker|xscreensaver' || echo none
for m in before after; do timeout 220 runuser -u user -- env DISPLAY=:0 XAUTHORITY=$W/xauth python3 $W/fwcap.py $m $W/out $V 2>&1 | grep -v -i "qt.qpa\|propagateSizeHints"; done
qvm-remove -q -f $V; echo "removed: $(qvm-check -q $V 2>/dev/null && echo NO || echo yes)"
rm -f $W/xauth; rm -rf $W/out/patched; cp $W/out/* $R/; sha256sum $R/*.png
