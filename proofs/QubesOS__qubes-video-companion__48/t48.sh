#!/bin/bash
# #48 video-companion sender: unsupported webcam port ID. Stock release4.3 build vs + PR commit, real qrexec call, vivid virtual webcam
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-cam2 e2e-l2-camrx"
CAM=e2e-l2-cam2; RX=e2e-l2-camrx; POL=/etc/qubes/policy.d/29-e2e-l2.policy; S=$B/shots/48; mkdir -p $S
hdr "qubes-video-companion#48 head 63d4b5b8c828 (cherry-picked onto release4.3 as 76269512)"
printf 'qvc.Webcam * %s %s allow\nqvc.WebcamDetach * %s %s allow\nqvc.WebcamAttach * %s %s allow\n' $RX $CAM $CAM $RX $CAM $RX > $POL; echo "-- temporary policy $POL:"; sed 's/^/   /' $POL
qvm-start -q $CAM 2>/dev/null; qvm-start -q $RX 2>/dev/null; sleep 2
qvm-run -p -u root --no-gui $CAM 'modprobe vivid n_devs=1 node_types=0x1 && sleep 1 && v4l2-ctl --list-devices 2>/dev/null | head -3; rpm -q qubes-video-companion-sender; uname -r'
call(){ # $1 tag $2 arg
  qvm-run -p --no-gui $RX "timeout 10 qrexec-client-vm $CAM qvc.Webcam+$2 > /tmp/q-$1.bin 2>/tmp/q-$1.err; echo \"   [$1] qvc.Webcam+$2: exit code \$?, \$(wc -c < /tmp/q-$1.bin) bytes of video received in 10 s\"" &
  sleep 5; echo "   [$1] in $CAM while the call runs: sender processes: $(qvm-run -p --no-gui $CAM 'pgrep -fc sender/webcam.py'); QubesDB: $(qvm-run -p --no-gui $CAM 'qubesdb-multiread /webcam-devices/ 2>/dev/null | tr "\n" " "')"
  wait
  echo "   [$1] sender messages: $(qvm-run -p --no-gui $CAM "journalctl --since -20s --no-pager 2>/dev/null | grep -iE 'Unsupported webcam|webcam.py' | tail -2 | cut -c1-200")"
}
echo; echo "######## stock sender (release4.3 build)"; call stock-video1 dev-video1
echo; echo "######## PR sender installed in $CAM (non-persistent AppVM root; $CAM restarted first so no stock sender is left)"
qvm-shutdown --wait $CAM; qvm-start -q $CAM; sleep 2; qvm-run -p -u root --no-gui $CAM 'modprobe vivid n_devs=1 node_types=0x1 && sleep 1 && ls /dev/video0' 
qvm-run -p -u root --no-gui $CAM 'cat > /tmp/s.rpm && rpm -Uvh --oldpackage /tmp/s.rpm 2>&1 | tail -1; rpm -q qubes-video-companion-sender' < $(ls $B/rpms/vcvm48/qubes-video-companion-sender-*.rpm)
call pr48-video1 dev-video1
echo; echo "######## regression with the PR sender: the normal webcam share, started in $RX with 'qubes-video-companion webcam $CAM'"
qvm-shutdown --wait $CAM; qvm-start -q $CAM; sleep 2; qvm-run -p -u root --no-gui $CAM 'modprobe vivid n_devs=1 node_types=0x1 && sleep 1 && ls /dev/video0'
qvm-run -p -u root --no-gui $CAM 'cat > /tmp/s.rpm && rpm -Uvh --oldpackage /tmp/s.rpm 2>&1 | tail -1; rpm -q qubes-video-companion-sender' < $(ls $B/rpms/vcvm48/qubes-video-companion-sender-*.rpm)
qvm-run -p -q $RX "setsid -f timeout 150 qubes-video-companion webcam $CAM > /tmp/qvc.log 2>&1 < /dev/null"; for i in $(seq 1 30); do sleep 3; qvm-run -p --no-gui $RX "grep -q Receiving /tmp/qvc.log" && break; done; sleep 5
DEV=$(qvm-run -p --no-gui $RX 'ls /dev/video* 2>/dev/null | head -1'); echo "   receiver: $(qvm-run -p --no-gui $RX 'grep -v -E "appindicator|Gdk-CRITICAL|^$" /tmp/qvc.log | tail -n 3 | tr "\n" " "'); loopback device in $RX: ${DEV:-none}"
echo "   frames from $DEV: $(qvm-run -p --no-gui $RX "T0=\$(date +%s%N); timeout 40 gst-launch-1.0 -q v4l2src device=$DEV num-buffers=30 ! fakesink sync=false >/tmp/gst.log 2>&1; R=\$?; echo gst exit \$R, 30 frames read in \$(( (\$(date +%s%N) - T0) / 1000000 )) ms; tail -n 2 /tmp/gst.log | tr '\n' ' '; v4l2-ctl -d $DEV --get-fmt-video 2>/dev/null | grep -E 'Width|Pixel' | tr -s ' ' | tr '\n' ' '")"
qvm-run -p -q $RX "setsid -f gst-launch-1.0 v4l2src device=$DEV ! videoconvert ! videoscale ! video/x-raw,width=640,height=360 ! ximagesink > /tmp/view.log 2>&1 < /dev/null"; sleep 10
echo "   viewer window on dom0: $(asuser timeout 5 xdotool search --name gst-launch | head -1)"
bash $B/shot.sh $S/48-regress-webcam-stream.png
qvm-run -p -q $RX '(pkill gst-launch; pkill -f qubes-video-companion)'; sleep 2
rm -f $POL; echo "policy file removed: $(ls $POL 2>&1)"
qvm-shutdown --wait $CAM $RX; echo "$CAM and $RX shut down"
