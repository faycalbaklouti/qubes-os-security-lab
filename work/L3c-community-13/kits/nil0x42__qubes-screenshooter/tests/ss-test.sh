#!/bin/bash
# Test for qubes-screenshooter: is a screenshot ever sent to a qube without
# border/EXIF stripping?  Real Xvfb + xfwm4 + xfce4-screenshooter + ImageMagick
# (Fedora 41, same versions as Qubes 4.3 dom0).  qvm-move-to-vm, qvm-run,
# notify-send and zenity are recording stubs because there is no Qubes here.
# usage: ss-test.sh <dir with scripts> <real|missing|noxwininfo>
D=${1:?dir}; MODE=${2:?mode}
Xvfb :5 -screen 0 1024x768x24 >/dev/null 2>&1 &
export DISPLAY=:5; sleep 1
dbus-uuidgen --ensure=/etc/machine-id 2>/dev/null; eval $(dbus-launch --sh-syntax 2>/dev/null)
xfwm4 --compositor=off --sm-client-disable >/tmp/xfwm4.log 2>&1 &
xterm -T "[work] demo window" -bg red -geometry 60x10+100+100 &
W=$(timeout 10 xdotool search --sync --class XTerm | head -1)
for i in $(seq 1 50); do xwininfo -id $W | grep -q "Relative upper-left X:  0" || break; sleep 0.2; done
xprop -id $W -f _QUBES_VMNAME 8s -set _QUBES_VMNAME work
for i in $(seq 1 50); do xprop -notype -root _NET_ACTIVE_WINDOW | grep -q ", 0x0" && break; sleep 0.2; done
mkdir -p /stub /work; rm -f /work/*
for t in qvm-move-to-vm qvm-run notify-send; do
  printf '#!/bin/sh\nprintf "%%s|" %s "$@" >> /work/calls.txt; echo >> /work/calls.txt\n[ %s = qvm-move-to-vm ] && cp "$2" /work/sent.png\nexit 0\n' $t $t > /stub/$t
  chmod +x /stub/$t
done
printf '#!/bin/sh\necho work\n' > /stub/zenity; printf '#!/bin/sh\necho "work  Running"\n' > /stub/qvm-ls; chmod +x /stub/zenity /stub/qvm-ls
export PATH=/stub:$PATH
# an image with a metadata comment for the region (chosen-vm) script
magick -size 50x40 xc:blue -set comment "secret-metadata-marker" /work/region.png
CW=$(xwininfo -id $W | awk '/Width:/{print $2}'); CH=$(xwininfo -id $W | awk '/Height:/{print $2}')
if [ "$MODE" = missing ]; then rpm -e --nodeps ImageMagick >/dev/null 2>&1; fi
# xwininfo is the other package the README asks Qubes 4.2+ users to install
if [ "$MODE" = noxwininfo ]; then rpm -e --nodeps xwininfo >/dev/null 2>&1; fi
echo "mode=$MODE mogrify=$(command -v mogrify || echo absent) $(rpm -q xfce4-screenshooter xfwm4 | tr '\n' ' ')"
echo "_NET_ACTIVE_WINDOW: $(xprop -notype -root _NET_ACTIVE_WINDOW)"
echo "client window size: ${CW}x${CH}"
fail=0
# 1) active-window script, driven by the real xfce4-screenshooter (Print shortcut)
timeout 30 xfce4-screenshooter -w -o "$D/send-screenshot-to-active-vm"; sleep 3
if [ -f /work/sent.png ]; then
  read -r a b c d e f g h < <(od -An -tu1 -j16 -N8 /work/sent.png)   # PNG IHDR width/height
  SW=$(( (a<<24)|(b<<16)|(c<<8)|d )); SH=$(( (e<<24)|(f<<16)|(g<<8)|h ))
  echo "active-vm: sent ${SW}x${SH} to qube"
  if [ "$SW" = "$CW" ] && [ "$SH" = "$CH" ]; then echo "active-vm: PASS (border stripped)"; else echo "active-vm: FAIL (sent with window border, title bar shows '[work]')"; fail=1; fi
else
  echo "active-vm: nothing sent; notify: $(grep '^notify-send' /work/calls.txt)"; echo "active-vm: PASS (failed closed)"
fi
rm -f /work/sent.png /work/calls.txt
# 2) chosen-vm script, called the way xfce4-screenshooter -r -o calls it
"$D/send-screenshot-to-chosen-vm" /work/region.png 2>&1 | sed 's/^/chosen-vm stderr: /'
if [ -f /work/sent.png ]; then
  if grep -aq secret-metadata-marker /work/sent.png; then echo "chosen-vm: FAIL (sent with metadata)"; fail=1; else echo "chosen-vm: PASS (metadata stripped)"; fi
else
  echo "chosen-vm: nothing sent; notify: $(grep '^notify-send' /work/calls.txt)"; echo "chosen-vm: PASS (failed closed)"
fi
echo "RESULT mode=$MODE: $([ $fail = 0 ] && echo PASS || echo FAIL)"
