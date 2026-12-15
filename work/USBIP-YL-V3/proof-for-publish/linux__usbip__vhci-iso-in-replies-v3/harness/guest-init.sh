#!/bin/sh
export PATH=/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
mkdir -p /tmp /run
mount -t tmpfs tmpfs /tmp
mount -t tmpfs tmpfs /run
mount -t debugfs debugfs /sys/kernel/debug
mount -t tracefs tracefs /sys/kernel/tracing 2>/dev/null
echo "4 4 1 7" > /proc/sys/kernel/printk
TEST=none; PORT=0; PORT2=0; TMUL=1
for tok in $(cat /proc/cmdline); do
  case "$tok" in
    test=*) TEST="${tok#test=}" ;;
    port=*) PORT="${tok#port=}" ;;
    port2=*) PORT2="${tok#port2=}" ;;
    tmul=*) TMUL="${tok#tmul=}" ;;
  esac
done
log() { echo "GUEST: $*"; }
wait_for() { i=0; while [ ! -e "$1" ] && [ $i -lt $(($2 * TMUL)) ]; do sleep 0.2; i=$((i+1)); done; [ -e "$1" ]; }
log "START test=$TEST kernel=$(uname -r) boot_id=$(cat /proc/sys/kernel/random/boot_id) tmul=$TMUL"
ip link set lo up
ip link set eth0 up
ip addr add 10.0.2.15/24 dev eth0
ip route add default via 10.0.2.2
modprobe usbip-core && modprobe vhci-hcd || log "MODPROBE_VHCI_FAILED"
md5sum /lib/modules/$(uname -r)/kernel/drivers/usb/usbip/*.ko
cat /sys/kernel/debug/usb/usbmon/0u > /tmp/usbmon.txt &
MON=$!
case "$TEST" in
uvc-*)
  modprobe uvcvideo
  echo 'p:uvcdi uvcvideo:uvc_video_decode_isoc urbbuf=+16(%di):x64' >> /sys/kernel/tracing/kprobe_events || log "KPROBE_ISOC_FAILED"
  echo 'p:uvcds uvcvideo:uvc_video_decode_start data=%cx:x64 len=%r8:s32' >> /sys/kernel/tracing/kprobe_events || log "KPROBE_START_FAILED"
  echo 1 > /sys/kernel/tracing/events/kprobes/enable 2>/dev/null || log "KPROBE_ENABLE_FAILED"
  vattach 10.0.2.2 "$PORT" 0 3 0x10002
  FR=12; [ "$TEST" = uvc-normal ] && FR=40
  if wait_for /dev/video0 150; then timeout $((25 * TMUL)) uvccap /dev/video0 $FR 12; else log "NO_VIDEO_DEVICE"; fi
  echo 0 > /sys/kernel/tracing/events/kprobes/enable 2>/dev/null
  if [ "$PORT2" != 0 ]; then
    i=0; while [ -e /dev/video0 ] && [ $i -lt $((50 * TMUL)) ]; do sleep 0.2; i=$((i+1)); done
    if [ -e /dev/video0 ]; then
      log "REATTACH_SKIPPED first device still present (connection not reset)"
    else
      log "REATTACH first device removed after the error; attaching a fresh normal device"
      vattach 10.0.2.2 "$PORT2" 1 3 0x10003
      if wait_for /dev/video0 150; then timeout $((25 * TMUL)) uvccap /dev/video0 5 10 | sed 's/^UVCCAP/REATTACH_UVCCAP/'; else log "REATTACH_NO_VIDEO_DEVICE"; fi
    fi
  fi
  ;;
sg-*)
  insmod /usr/local/lib/isosg_test.ko
  vattach 10.0.2.2 "$PORT" 0 3 0x10002
  i=0; while ! dmesg | grep -q 'ISOSG round\|ISOSG submit\|ISOSG timeout' && [ $i -lt $((75 * TMUL)) ]; do sleep 0.2; i=$((i+1)); done
  ;;
uac-*)
  modprobe snd-usb-audio
  vattach 10.0.2.2 "$PORT" 0 3 0x10002
  if wait_for /dev/snd/pcmC0D0c 150; then timeout $((12 * TMUL)) uaccap /dev/snd/pcmC0D0c 2; else log "NO_PCM_DEVICE"; fi
  ;;
esac
sleep 1
kill $MON 2>/dev/null
echo "=== VHCI_STATUS ==="; head -4 /sys/devices/platform/vhci_hcd.0/status
echo "=== USBMON_ISO_BEGIN ==="; grep -E ' Z[io]:' /tmp/usbmon.txt | head -1500; echo "=== USBMON_ISO_END ==="
echo "=== KPROBE_BEGIN ==="; grep -v '^#' /sys/kernel/tracing/trace 2>/dev/null | head -600; echo "=== KPROBE_END ==="
echo "=== DMESG_BEGIN ==="; dmesg; echo "=== DMESG_END ==="
log "END"
poweroff -f
