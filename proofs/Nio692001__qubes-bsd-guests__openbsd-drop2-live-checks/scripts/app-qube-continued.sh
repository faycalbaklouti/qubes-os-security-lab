#!/bin/bash
set -u
L=.
cd "$L" || exit 1
exec > "$L/C-live-full.log" 2>&1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }
XENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0"
LIN=test-net
OB=obsd-app

say "cleanup stuck linux-app and verify running qubes"
pkill -f "B2-appvm-drop2.sh" 2>/dev/null || true
qvm-kill linux-app 2>/dev/null || true
qvm-remove -f linux-app 2>/dev/null || true
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u
run xl list

say "=== PART A: FINISH B2 CHECKS (qvm-copy as user, qvm-open-in-vm URL root vs user, OpenInVM/OpenURL absent, inbound TCP probe, no auto-xterm, qubes-fstrim) ==="
cat > /etc/qubes/policy.d/29-test.policy << 'POL'
qubes.Filecopy * obsd-app @default allow target=test-net
qubes.Filecopy * test-net obsd-app allow
qubes.OpenURL * obsd-app test-net allow
qubes.OpenInVM * test-net obsd-app allow
qubes.OpenURL * test-net obsd-app allow
POL

echo "--- 1. qvm-copy as normal user (default-on doas in drop 2) ---"
run qvm-run -p -u user $OB 'echo "DROP2-USER-QVM-COPY-OK" > /home/user/copy-test.txt && qvm-copy --without-progress /home/user/copy-test.txt'
run qvm-run -p -u user $LIN 'cat /home/user/QubesIncoming/obsd-app/copy-test.txt'

echo "--- 2. Verify OpenInVM / OpenURL absent on OpenBSD (must exit 127) ---"
run qvm-run -p -u user $LIN 'qrexec-client-vm obsd-app qubes.OpenInVM </dev/null'
run qvm-run -p -u user $LIN 'qrexec-client-vm obsd-app qubes.OpenURL </dev/null'

echo "--- 3. Verify qvm-open-in-vm with URL as root vs as user (testing root doas bug in drop 2!) ---"
qvm-run -p -u root $LIN 'rm -f /tmp/openurl-seen.txt; cat > /etc/qubes-rpc/qubes.OpenURL << "SH"
#!/bin/sh
cat >> /tmp/openurl-seen.txt
SH
chmod 755 /etc/qubes-rpc/qubes.OpenURL' </dev/null 2>&1
run qvm-run -p -u root $OB '/usr/local/bin/qvm-open-in-vm test-net https://example.com/from-root'
run qvm-run -p -u user $OB '/usr/local/bin/qvm-open-in-vm test-net https://example.com/from-user'
run qvm-run -p -u root $LIN 'cat /tmp/openurl-seen.txt 2>&1 || echo NO_URL'

echo "--- 4. Inbound TCP probe from netvm ($LIN) into OpenBSD drop 2 ($OB) ---"
OB_IP=$(qvm-prefs $OB ip)
echo "OB_IP=$OB_IP"
qvm-run -u user $OB 'nohup sh -c "printf OBSD-DROP2-LISTENER-OK\\n | nc -l 8001" >/dev/null 2>&1 &' </dev/null
sleep 2
run qvm-run -p -u root $LIN "python3 - <<PY
import socket
for label, ip, port in [
    ('OBSD-DROP2:22 (sshd)', '$OB_IP', 22),
    ('OBSD-DROP2:8001 (user listener)', '$OB_IP', 8001),
]:
    s = socket.socket()
    s.settimeout(3)
    try:
        s.connect((ip, port))
        try: data = s.recv(128)
        except Exception as e: data = repr(e).encode()
        print(f'{label} ({ip}:{port}): CONNECTED banner={data!r}')
        s.close()
    except Exception as e:
        print(f'{label} ({ip}:{port}): BLOCKED/ERR {e}')
PY"

echo "--- 5. Confirm NO auto-opened xterm window on dom0 :0 and check qubes-icon-sender ---"
env $XENV xdotool search --name "obsd-app" 2>&1 | while read w; do echo "WIN $w: $(env $XENV xdotool getwindowname "$w" 2>/dev/null)"; done || true
run qvm-run -p -u root $OB 'ps ax -o pid,user,comm,args | grep -E "xterm|icon|sleep" | grep -v grep; grep -i icon /var/log/messages /var/log/daemon 2>/dev/null | tail -n 10'

echo "--- 6. Check qubes-fstrim -n on sd1 a and sd0 a ---"
run qvm-run -p -u root $OB '/usr/local/sbin/qubes-fstrim sd1 a -n 2>&1; echo "fstrim_rw_rc=$?"'

rm -f /etc/qubes/policy.d/29-test.policy

say "=== PART B: BIDIRECTIONAL CLIPBOARD (OpenBSD drop 2 <-> dom0 <-> Linux) ==="
qvm-run -p -u user $OB  'cat > /tmp/obsd_clip.py && chmod 755 /tmp/obsd_clip.py' < "$L/obsd_clip.py"
qvm-run -p -u user $LIN 'cat > /tmp/obsd_clip.py && chmod 755 /tmp/obsd_clip.py' < "$L/obsd_clip.py"
rm -f /var/run/qubes/qubes-clipboard.bin*

echo "--- B1. Direction 1: OpenBSD -> dom0 -> Linux ---"
qvm-run -u user $OB  'DISPLAY=:0 /usr/local/bin/python3 /tmp/obsd_clip.py serve "TEST-01-OBSD-TO-LIN-12345" 35 TEST_01_OBSD_CLIP > /tmp/clip1.log 2>&1 &' </dev/null
qvm-run -u user $LIN 'DISPLAY=:0 /usr/bin/python3 /tmp/obsd_clip.py win TEST_01_LIN_CLIP 35 > /tmp/clip1.log 2>&1 &' </dev/null
OW=""; LW=""
for i in $(seq 1 20); do
    OW=$(env $XENV xdotool search --name "TEST_01_OBSD_CLIP" 2>/dev/null | head -n 1)
    LW=$(env $XENV xdotool search --name "TEST_01_LIN_CLIP" 2>/dev/null | head -n 1)
    [ -n "$OW" ] && [ -n "$LW" ] && break
    sleep 1
done
echo "Found dom0 windows: OW=[$OW] LW=[$LW]"
if [ -n "$OW" ] && [ -n "$LW" ]; then
    env $XENV xdotool windowactivate --sync "$OW" 2>&1 || true
    sleep 1
    env $XENV xdotool key --clearmodifiers ctrl+shift+c 2>&1 || true
    sleep 2
    echo "dom0 clipboard after Ctrl+Shift+C on OpenBSD:"
    echo "  bin=[$(cat /var/run/qubes/qubes-clipboard.bin 2>/dev/null || echo MISSING)]"
    echo "  source=[$(cat /var/run/qubes/qubes-clipboard.bin.source 2>/dev/null || echo MISSING)]"
    echo "  metadata=[$(cat /var/run/qubes/qubes-clipboard.bin.metadata 2>/dev/null || echo MISSING)]"

    env $XENV xdotool windowactivate --sync "$LW" 2>&1 || true
    sleep 1
    env $XENV xdotool key --clearmodifiers ctrl+shift+v 2>&1 || true
    sleep 2
    echo "Linux CLIPBOARD after Ctrl+Shift+V:"
    run qvm-run -p -u user $LIN 'DISPLAY=:0 /usr/bin/python3 /tmp/obsd_clip.py get'
    echo "dom0 clipboard size after paste: $(stat -c %s /var/run/qubes/qubes-clipboard.bin 2>/dev/null || echo ABSENT)"
    run qvm-run -p -u user $OB 'cat /tmp/clip1.log'
else
    echo "ERROR: windows not found"
    env $XENV xdotool search --name ".*" 2>/dev/null | while read w; do echo "W $w: $(env $XENV xdotool getwindowname "$w" 2>/dev/null)"; done | head -n 30
fi
qvm-run -u user $OB  'pkill -f obsd_clip.py 2>/dev/null || true' </dev/null
qvm-run -u user $LIN 'pkill -f obsd_clip.py 2>/dev/null || true' </dev/null
sleep 1

echo "--- B2. Direction 2: Linux -> dom0 -> OpenBSD (quiet-guest stale-timestamp test for drop 2 fresh_server_time) ---"
run qvm-run -p -u user $OB 'DISPLAY=:0 /usr/local/bin/python3 /tmp/obsd_clip.py serve "OLD-LOCAL-CLIP" 1 OLD_OWNER_WIN'
sleep 1
qvm-run -u user $LIN 'DISPLAY=:0 /usr/bin/python3 /tmp/obsd_clip.py serve "TEST-01-LIN-TO-OBSD-67890" 35 TEST_01_LIN_CLIP2 > /tmp/clip2.log 2>&1 &' </dev/null
qvm-run -u user $OB  'DISPLAY=:0 /usr/local/bin/python3 /tmp/obsd_clip.py win TEST_01_OBSD_CLIP2 35 > /tmp/clip2.log 2>&1 &' </dev/null
OW2=""; LW2=""
for i in $(seq 1 20); do
    OW2=$(env $XENV xdotool search --name "TEST_01_OBSD_CLIP2" 2>/dev/null | head -n 1)
    LW2=$(env $XENV xdotool search --name "TEST_01_LIN_CLIP2" 2>/dev/null | head -n 1)
    [ -n "$OW2" ] && [ -n "$LW2" ] && break
    sleep 1
done
echo "Found dom0 windows: LW2=[$LW2] OW2=[$OW2]"
if [ -n "$OW2" ] && [ -n "$LW2" ]; then
    env $XENV xdotool windowactivate --sync "$LW2" 2>&1 || true
    sleep 1
    env $XENV xdotool key --clearmodifiers ctrl+shift+c 2>&1 || true
    sleep 2
    echo "dom0 clipboard after Ctrl+Shift+C on Linux:"
    echo "  bin=[$(cat /var/run/qubes/qubes-clipboard.bin 2>/dev/null || echo MISSING)]"
    echo "  source=[$(cat /var/run/qubes/qubes-clipboard.bin.source 2>/dev/null || echo MISSING)]"

    env $XENV xdotool windowactivate --sync "$OW2" 2>&1 || true
    sleep 1
    env $XENV xdotool key --clearmodifiers ctrl+shift+v 2>&1 || true
    sleep 2
    echo "OpenBSD CLIPBOARD after Ctrl+Shift+V:"
    run qvm-run -p -u user $OB 'DISPLAY=:0 /usr/local/bin/python3 /tmp/obsd_clip.py get'
    echo "dom0 clipboard size after paste: $(stat -c %s /var/run/qubes/qubes-clipboard.bin 2>/dev/null || echo ABSENT)"
fi
qvm-run -u user $OB  'pkill -f obsd_clip.py 2>/dev/null || true' </dev/null
qvm-run -u user $LIN 'pkill -f obsd_clip.py 2>/dev/null || true' </dev/null

say "=== PART C: AUDIO PLAYBACK & CAPTURE ISOLATION (OpenBSD sndio <-> dom0 PipeWire) ==="
run ps -ef | grep -E "pacat-simple-vchan.*$OB" | grep -v grep || true
su - user -c 'XDG_RUNTIME_DIR=/run/user/1000 wpctl status' </dev/null 2>&1 | grep -A 35 "Streams:" || true
run qvm-run -p -u root $OB '
ps ax -o pid,user,group,comm,args | grep -E "qubes-audio|sndio" | grep -v grep
echo "audio xid: $(qubesdb-read /qubes-audio-domain-xid 2>&1)"
ls -laR /tmp/sndio* 2>&1 || true
'
run qvm-run -p -u user $OB '/usr/local/bin/python3 - << "PY"
import math, struct, wave
rate = 44100; dur = 2.5; n = int(rate * dur)
with wave.open("/tmp/tone440.wav", "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(rate)
    frames = bytearray()
    for i in range(n):
        v = int(16000 * math.sin(2.0 * math.pi * 440.0 * i / rate))
        frames += struct.pack("<hh", v, v)
    w.writeframes(frames)
print("wrote /tmp/tone440.wav bytes=", len(frames))
PY'

echo "--- Baseline dom0 Dummy Output monitor (silence before playback) ---"
su - user -c 'XDG_RUNTIME_DIR=/run/user/1000 python3 /tmp/test-01-dom0-rec.py 1.0 auto_null.monitor' </dev/null 2>&1

echo "--- Play 440 Hz tone from OpenBSD via aucat while recording dom0 Dummy Output monitor ---"
qvm-run -u user $OB 'aucat -i /tmp/tone440.wav > /tmp/aucat-play.log 2>&1' </dev/null &
PLAY_PID=$!
sleep 0.3
su - user -c 'XDG_RUNTIME_DIR=/run/user/1000 python3 /tmp/test-01-dom0-rec.py 2.5 auto_null.monitor' </dev/null 2>&1
wait $PLAY_PID; echo "aucat play rc=$?"
run qvm-run -p -u user $OB 'cat /tmp/aucat-play.log'

echo "--- Capture isolation check (mic NOT attached to OpenBSD): must record pure silence ---"
run qvm-run -p -u user $OB '
rm -f /tmp/rec.wav
timeout 2 aucat -o /tmp/rec.wav 2>&1; echo "aucat_rec_rc=$?"
/usr/local/bin/python3 - << "PY"
import os, struct, wave
if not os.path.exists("/tmp/rec.wav"):
    print("NO_REC_WAV")
else:
    with wave.open("/tmp/rec.wav", "rb") as w:
        n = w.getnframes(); ch = w.getnchannels(); sw = w.getsampwidth(); sr = w.getframerate()
        raw = w.readframes(n)
    if sw == 2 and len(raw) >= 2:
        vals = struct.unpack(f"<{len(raw)//2}h", raw)
        peak = max(abs(x) for x in vals)
        nz = sum(1 for x in vals if x != 0)
        print(f"CAPTURED frames={n} ch={ch} sr={sr} peak={peak} nonzero={nz}")
    else:
        print(f"CAPTURED frames={n} bytes={len(raw)}")
PY'

say "=== PART D: LIVE USB ATTACH & DETACH via qvhci(4) (dummy_hcd + usb_f_mass_storage + qvm-usb from $LIN) ==="
run qvm-run -p -u root $LIN '
set -e
modprobe dummy_hcd
modprobe libcomposite
modprobe usb_f_mass_storage
modprobe usbip-core
modprobe usbip-host

dd if=/dev/zero of=/tmp/usb-disk.img bs=1M count=8 status=none
printf "TEST-01-QVHCI-USB-TEST-MARKER-OK\n" | dd of=/tmp/usb-disk.img bs=512 count=1 conv=notrunc status=none

G=/sys/kernel/config/usb_gadget/g1
if [ -d "$G" ]; then echo "" > "$G/UDC" 2>/dev/null || true; fi
mkdir -p "$G"
echo 0x1d6b > "$G/idVendor"
echo 0x0104 > "$G/idProduct"
echo 0x0200 > "$G/bcdUSB"
mkdir -p "$G/strings/0x409"
echo "TEST-01-0001" > "$G/strings/0x409/serialnumber"
echo "QubesAudit" > "$G/strings/0x409/manufacturer"
echo "VirtualUSBStick" > "$G/strings/0x409/product"
mkdir -p "$G/configs/c.1/strings/0x409"
echo "MassStorage" > "$G/configs/c.1/strings/0x409/configuration"
mkdir -p "$G/functions/mass_storage.0"
echo /tmp/usb-disk.img > "$G/functions/mass_storage.0/lun.0/file"
echo 1 > "$G/functions/mass_storage.0/lun.0/removable"
ln -sf "$G/functions/mass_storage.0" "$G/configs/c.1/"
UDC=$(ls /sys/class/udc | head -n 1)
echo "Binding to UDC=$UDC"
echo "$UDC" > "$G/UDC"
sleep 2
lsusb
'

sleep 2
echo "--- qvm-usb list in dom0 ---"
run qvm-usb list
DEV=$(qvm-usb list --raw-data 2>/dev/null | awk -F'|' -v q="$LIN" '$1 ~ ("^" q ":") {print $1; exit}')
if [ -z "$DEV" ]; then
    DEV=$(qvm-usb list 2>/dev/null | awk -v q="$LIN" '$1 ~ ("^" q ":") {print $1; exit}')
fi
echo "Detected virtual USB device: [$DEV]"

if [ -n "$DEV" ]; then
    echo "--- OpenBSD state BEFORE USB attach ---"
    run qvm-run -p -u root $OB 'sysctl hw.disknames; usbdevs -v 2>&1; ls -la /dev/qvhci 2>&1'

    echo "--- qvm-usb attach $OB $DEV ---"
    run qvm-usb attach $OB "$DEV"
    sleep 3
    run qvm-usb list

    echo "--- OpenBSD state AFTER USB attach ---"
    run qvm-run -p -u root $OB '
    ls -la /dev/qvhci /var/run/qubes/usb-import-* 2>&1 || true
    ps ax -o pid,user,comm,args | grep qvhci | grep -v grep || true
    usbdevs -v 2>&1 || true
    sysctl hw.disknames
    dmesg | tail -n 25
    NEWDISK=$(sysctl -n hw.disknames | tr "," "\n" | awk -F: "/^sd[2-9]:/ {print \$1; exit}")
    echo "NEWDISK=[$NEWDISK]"
    if [ -n "$NEWDISK" ]; then
        MARKER=$(dd if="/dev/r${NEWDISK}c" bs=512 count=1 2>/dev/null | strings -n 8 | head -n 5)
        echo "READ_FROM_USB_DISK: [$MARKER]"
    fi
    '

    echo "--- qvm-usb detach $OB $DEV ---"
    run qvm-usb detach $OB "$DEV"
    sleep 2
    run qvm-usb list
    echo "--- OpenBSD state AFTER USB detach ---"
    run qvm-run -p -u root $OB '
    ps ax -o pid,user,comm,args | grep qvhci | grep -v grep || echo "qvhci-import exited cleanly"
    ls -la /var/run/qubes/usb-import-* 2>&1 || true
    dmesg | tail -n 15
    sysctl hw.disknames
    '
else
    echo "ERROR: virtual USB device did not appear in qvm-usb list"
    run qvm-run -p -u root $LIN 'qubesdb-multiread /qubes-usb-devices/ 2>&1 || true'
fi

echo "C-LIVE-FULL-DONE"
