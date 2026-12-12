# common helpers for L2 e2e runs on bare-metal host dom0 (sourced)
B=/root/e2e/L2
export UENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
ts(){ date -u +%FT%TZ; }
hdr(){ echo "== $(ts) $1"; echo "host: $(hostname) $(cat /etc/qubes-release) kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"; }
asuser(){ runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
gpkgs(){ rpm -q qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux; }
gset(){ echo "-- install $1"; bash $B/pkg.sh set $1 2>&1 | grep -E 'Updating|Downgrading|Installing|rror|fail' | sed 's/^/   /'; gpkgs | sed 's/^/   installed: /'; echo "   sha256 /usr/bin/qubes-guid $(sha256sum /usr/bin/qubes-guid | cut -c1-16)  /usr/bin/pacat-simple-vchan $(sha256sum /usr/bin/pacat-simple-vchan | cut -c1-16)"; }
restore_stock(){ echo "-- restore stock packages"; bash $B/pkg.sh set stock '^qubes-(gui|audio)' >/dev/null 2>&1; bash $B/pkg.sh check stock '^qubes-(gui|audio)' | sed 's/^/   /'; for p in qubes-gui-daemon qubes-audio-daemon qubes-gui-dom0; do echo "   rpm -V $p: $(rpm -V $p >/dev/null 2>&1 && echo clean || rpm -V $p | head -3)"; done; }
# whole-screen recording of every test that sources this file (frames at ~2 fps, stopped on exit)
REC_NAME=$(basename "$0" .sh); REC_DIR=/var/tmp/l2e/rec/$REC_NAME-$(date -u +%H%M%S); REC_STOP=$REC_DIR.stop
mkdir -p /var/tmp/l2e/rec; chmod 777 /var/tmp/l2e/rec
( runuser -u user -- env $UENV timeout 3600 python3 /var/tmp/l2e/rec.py $REC_DIR $REC_STOP 3600 > $REC_DIR.log 2>&1 & )
REC_PID=0
trap 'touch $REC_STOP; sleep 1; pkill -f "rec.py $REC_DIR" 2>/dev/null; R=""; for q in ${L2Q:-}; do qvm-check -q --running $q 2>/dev/null && R="$R $q"; done; [ -n "$R" ] && qvm-shutdown --wait $R && echo "shut down after the test:$R"' EXIT
echo "screen recording: $REC_DIR (root window frames, ~2 fps)"
dmcheck(){ echo "   suspended dm devices ($1): $(dmsetup info -c --noheadings -o name,attr 2>/dev/null | awk '$2 ~ /s/' | tr '\n' ' ')"; }
