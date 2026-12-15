#!/bin/bash
# #48 regression only (rerun): the normal webcam share with the PR sender, fresh qubes
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-cam2 e2e-l2-camrx"
CAM=e2e-l2-cam2; RX=e2e-l2-camrx; S=$B/shots/48; mkdir -p $S; POL=/etc/qubes/policy.d/29-e2e-l2.policy
hdr "qubes-video-companion#48 head 63d4b5b8c828 (cherry-picked onto release4.3 as 76269512): regression rerun"
qvm-shutdown --wait $CAM $RX 2>/dev/null
printf "qvc.Webcam * $RX $CAM allow\nqvc.WebcamDetach * $CAM $RX allow\nqvc.WebcamAttach * $CAM $RX allow\n" > $POL; echo "-- temporary policy $POL:"; sed 's/^/   /' $POL
qvm-start -q $CAM $RX
qvm-run -p -u root --no-gui $CAM 'modprobe vivid n_devs=1 node_types=0x1 && sleep 1 && ls /dev/video0; cat > /tmp/s.rpm && rpm -Uvh --oldpackage /tmp/s.rpm >/dev/null 2>&1; rpm -q qubes-video-companion-sender' < $(ls $B/rpms/vcvm48/qubes-video-companion-sender-*.rpm)
echo "######## regression with the PR sender: 'qubes-video-companion webcam $CAM' in $RX"
qvm-run -p -q $RX "setsid -f timeout 150 qubes-video-companion webcam $CAM > /tmp/qvc.log 2>&1 < /dev/null"; sleep 25
echo "   receiver: $(qvm-run -p --no-gui $RX 'grep -v -E "appindicator|Gdk-CRITICAL|^$" /tmp/qvc.log | tail -n 3 | tr "\n" " "')"
echo "   processes in $RX: $(qvm-run -p --no-gui $RX 'pgrep -af "receiver.py|qubes-video-companion webcam" | cut -c1-120 | tr "\n" ";"')"
echo "   processes in $CAM: $(qvm-run -p --no-gui $CAM 'pgrep -af webcam.py | cut -c1-120 | tr "\n" ";"')"
DEV=$(qvm-run -p --no-gui $RX 'ls /dev/video* 2>/dev/null | head -1'); echo "   loopback device in $RX: ${DEV:-none}"
echo "   frames from $DEV: $(qvm-run -p --no-gui $RX "timeout 40 gst-launch-1.0 -q v4l2src device=$DEV num-buffers=30 ! fakesink sync=false >/tmp/gst.log 2>&1; echo gst exit \$?; tail -n 2 /tmp/gst.log | tr '\n' ' '")"
qvm-run -p -q $RX "setsid -f gst-launch-1.0 v4l2src device=$DEV ! videoconvert ! videoscale ! video/x-raw,width=640,height=360 ! ximagesink > /tmp/view.log 2>&1 < /dev/null"; sleep 10
echo "   viewer window on dom0: $(asuser timeout 5 xdotool search --name gst-launch | head -1)"
bash $B/shot.sh $S/48-regress-webcam-stream.png
qvm-run -p -q $RX 'pkill gst-launch; pkill -f qubes-video-companion; true'; sleep 2
rm -f $POL; echo "policy file removed: $(ls $POL 2>&1)"
qvm-shutdown --wait $CAM $RX; echo "$CAM and $RX shut down"
