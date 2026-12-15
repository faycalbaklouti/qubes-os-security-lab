set -u
W=/tmp/l2as
R=/root/completion-20261212/l2
rm -rf $W; mkdir -p $W/out $R
cat > $W/l2spoke.py
cp /run/lightdm/root/:0 $W/xauth; chown -R user: $W; chmod 600 $W/xauth
rpm -q qubes-anaconda-addon anaconda-gui qubes-mgmt-salt-dom0-virtual-machines
for m in before after; do timeout 90 runuser -u user -- env DISPLAY=:0 XAUTHORITY=$W/xauth python3 $W/l2spoke.py $m $W/out 2>&1 | grep -v -i "gtk-warning\|deprecat\|^ *$" | tail -25; done
cp $W/out/*.png $R/ 2>/dev/null; ls -la $W/out
