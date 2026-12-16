#!/bin/bash
# t280v3.sh <fedora|debian> <tag>... : run in dom0 under /root/e2e/LOCK.display. For each tag, boot
# the throwaway qube, install the packages in pkgs/<tag> into its root, and check the GUI.
set -u
D=/root/e2e/RV3GA; OS=$1; shift
UENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
asuser(){ runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
case $OS in
  fedora) TPL=fedora-44-xfce; DRV=/usr/lib64/xorg/modules/drivers/dummyqbs_drv.so;;
  debian) TPL=debian-13-xfce; DRV=/usr/lib/xorg/modules/drivers/dummyqbs_drv.so;;
esac
VM=e2e-rv3ga-$OS
mkdir -p /var/tmp/rv3ga; cp $D/orwins.py /var/tmp/rv3ga/; chmod 755 /var/tmp/rv3ga; chmod 644 /var/tmp/rv3ga/orwins.py
trap 'qvm-shutdown -q --wait $VM 2>/dev/null; qvm-remove -q -f $VM && echo "removed $VM"' EXIT
echo "== $(date -u +%FT%TZ) $OS, template $TPL"
echo "dom0: $(cat /etc/qubes-release), $(rpm -q qubes-gui-daemon), xen $(xl info | awk '/xen_version/{print $3}'), KSM run=$(cat /sys/kernel/mm/ksm/run)"
qvm-create -q --class AppVM --template $TPL --label green --property netvm="" $VM
at(){ local s; s=$(echo "$T0 + $1 - $(date +%s.%N)" | bc); case $s in -*) ;; *) sleep $s;; esac; }
geom(){ local w; w=$(asuser timeout 5 xdotool search --onlyvisible --name "$1" | head -1)
  [ -z "$w" ] && { echo "not visible"; return; }
  asuser timeout 5 xdotool getwindowgeometry --shell $w | awk -F= '/WIDTH|HEIGHT/{printf "%s ", $2}'; echo; }
n=0
for tag in "$@"; do
  n=$((n+1)); echo; echo "######## arm $n: $tag"
  qvm-start -q $VM; sleep 3
  qvm-run -p -u root --no-gui $VM 'cat > /root/inst.sh' < $D/inst.sh
  tar -C $D/pkgs/$tag -cf - . | qvm-run -p -u root --no-gui $VM 'rm -rf /root/p && mkdir /root/p && cd /root/p && tar -xf - && bash /root/inst.sh'
  pkill -f "qubes-guid -N $VM "; sleep 1; asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1; sleep 3
  qvm-run -p --no-gui $VM "(rpm -q qubes-gui-agent 2>/dev/null || dpkg-query -W qubes-gui-agent xserver-xorg-video-dummyqbs) | sed 's/^/  /'
    sha256sum $DRV | sed 's/^/  /'; Xorg -version 2>&1 | grep 'X.Org X Server' | sed 's/^/  /'"
  qvm-run -p --no-gui $VM 'cat > /home/user/gtkload.py' < $D/gtkload.py
  T0=$(date +%s.%N)
  qvm-run -q --no-gui $VM 'rm -f anim.out; (python3 gtkload.py anim anim.out >/dev/null 2>&1 &)'
  at 4; qvm-run -q --no-gui $VM '(python3 gtkload.py argb > argb.err 2>&1 &); (python3 gtkload.py tray > tray.err 2>&1 &); (python3 gtkload.py popup > popup.err 2>&1 &); (xterm -geometry 50x8+560+440 -title RV3-XTERM -e "sleep 120" > xterm.err 2>&1 &)'
  at 25.5; echo "  t=25.5 s, after resize to 640x400: RV3-ANIM $(geom RV3-ANIM)"
  at 28.5; echo "  t=28.5 s, after hide: RV3-ANIM $(geom RV3-ANIM)"
  at 32;   echo "  t=32 s, after show: RV3-ANIM $(geom RV3-ANIM)"
  at 34
  bash $D/shot.sh $D/shots/$OS-$n-$tag-a.png >/dev/null; bash $D/shot.sh $D/shots/$OS-$n-$tag-b.png >/dev/null
  w=$(asuser timeout 5 xdotool search --onlyvisible --name RV3-ANIM | head -1)
  eval "$(asuser timeout 5 xdotool getwindowgeometry --shell $w)"
  echo "  t=34 s, two full-screen shots 2 s apart: $(python3 $D/diffshot.py $D/shots/$OS-$n-$tag-a.png $D/shots/$OS-$n-$tag-b.png $X $Y $WIDTH $HEIGHT)"
  echo "  windows of $VM on dom0: $(asuser timeout 5 xdotool search --onlyvisible --name 'RV3-' | while read w; do asuser timeout 3 xdotool getwindowname $w; done | sed "s/\[$VM\] //" | sort | tr '\n' ' ')"
  echo "  override-redirect windows over 20x20: $(asuser timeout 5 python3 /var/tmp/rv3ga/orwins.py | awk '$4>20 && $5>20 {print $4"x"$5"+"$2"+"$3}' | tr '\n' ' ')"
  echo "  test programs in the qube: $(qvm-run -p --no-gui $VM 'pgrep -a -f "gtkload.py|RV3-XTERM" | awk "{print \$NF==\"120\" ? \"xterm\" : \$3}" | sort | tr "\n" " "')"
  at 47
  qvm-run -p -u root --no-gui $VM 'echo "  GTK repaint, 20 s: $(cat /home/user/anim.out)"
    L=$(ls -t /var/log/Xorg.*.log /home/user/.local/share/xorg/Xorg.*.log 2>/dev/null | head -1)
    if [ -n "$L" ] && [ -r "$L" ] && [ "$L" -nt /root/arm-start ] && grep -q dummyqbs "$L"; then
      echo "  Xorg log $L (this run, dummyqbs loaded): $(grep -c -E "can.t dump window|Failed to allocate" "$L") lines with \"can'"'"'t dump window\" or \"Failed to allocate\""
    else echo "  Xorg log: no current log found, check incomplete"; fi'
  qvm-shutdown -q --wait $VM
done
