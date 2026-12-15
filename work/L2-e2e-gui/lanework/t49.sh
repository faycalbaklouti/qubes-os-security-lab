#!/bin/bash
# #49 video-companion core3ext (qubesd extension) with malformed webcam QubesDB entries from a backend qube
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-cam2"
CAM=e2e-l2-cam2
hdr "qubes-video-companion#49 head 8cc65e2e89a6 (cherry-picked onto release4.3 as 1e21b185)"
rpm -q qubes-core-dom0 qubes-video-companion-dom0 v4l-utils
echo "-- qubes-video-companion-dom0 is installed with --nodeps: its tray-icon/GStreamer dependencies (libayatana-appindicator-gtk3, gstreamer1-plugins-good, v4l-utils) are for the dom0 viewer, not for the qubesd extension under test"
qvm-start -q $CAM 2>/dev/null; sleep 2; qvm-check --running $CAM || { echo "FATAL: $CAM did not start"; exit 1; }
W(){ qvm-run -p -u root --no-gui $CAM "$1"; }
qd(){ dmcheck before-restart; systemctl restart qubesd; for i in $(seq 1 60); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done; echo "   qubesd restarted: $(systemctl is-active qubesd)"; dmcheck after-restart; }
listing(){ # $1 case label
  T=$(date '+%Y-%m-%d %H:%M:%S'); sleep 1
  OUT=$(timeout 60 qvm-device webcam list 2>&1); RC=$?
  echo "   [$1] qvm-device webcam list -> exit $RC"; echo "$OUT" | sed 's/^/       /' | head -6
  sleep 2
  echo "   [$1] qubesd journal since $T: $(journalctl -u qubesd --since "$T" --no-pager | grep -cE 'Traceback') tracebacks; errors: $(journalctl -u qubesd --since "$T" --no-pager | grep -oE '(RecursionError|ValueError|UnicodeDecodeError)[^\n]{0,80}' | sort | uniq -c | tr '\n' ';' | cut -c1-300)"
  journalctl -u qubesd --since "$T" --no-pager | grep -E "webcam|Invalid format|invalid parent" | grep -v Traceback | tail -n 3 | cut -c1-220 | sed 's/^/       journal: /'
}
cases(){
  W 'qubesdb-rm /webcam-devices/' >/dev/null 2>&1
  W 'qubesdb-write /webcam-devices/video3/parent "usb:2-1" /webcam-devices/video3/formats/0 "640x480x30"'; listing "valid webcam (parent usb:2-1, 640x480x30)"
  W 'qubesdb-rm /webcam-devices/; qubesdb-write /webcam-devices/video0/parent "webcam:video0"'; listing "self-referential parent webcam:video0"
  W 'qubesdb-rm /webcam-devices/; qubesdb-write /webcam-devices/video1/parent "nocolon"'; listing "parent without colon"
  W "qubesdb-rm /webcam-devices/; qubesdb-write /webcam-devices/video2/parent usb:2-1 /webcam-devices/video2/formats/0 \"\$(printf '\\377\\376640x480x30')\"; qubesdb-read /webcam-devices/video2/formats/0 | od -c | head -1"
  listing "non-ASCII format bytes"
  echo "   [non-ASCII format] attach attempt (reads formats): $(timeout 60 qvm-device webcam attach e2e-l2-app $CAM:video2 2>&1 | tail -1)"
  W 'qubesdb-rm /webcam-devices/'
}
for build in vcd43base vcd4349; do
  echo; echo "######## $build"; rpm -Uvh --nodeps --oldpackage --replacepkgs $B/rpms/$build/qubes-video-companion-dom0-*.rpm 2>&1 | tail -1; rpm -q qubes-video-companion-dom0
  qd; cases
done
echo; echo "######## restore: remove qubes-video-companion-dom0 (not installed before the test)"
rpm -e qubes-video-companion-dom0; echo "   $(rpm -q qubes-video-companion-dom0)"; qd
qvm-shutdown --wait $CAM
