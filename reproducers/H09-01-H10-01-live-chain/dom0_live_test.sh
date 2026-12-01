#!/bin/bash
set -euo pipefail
VM=h10-lab
VDEV=51840
GUEST_DEV=/dev/xvdi
NAME=h09h10delay
IMG=/var/lib/qubes/h09h10-delay.img
TR=/sys/kernel/tracing
TI=$TR/instances/h09h10
LOOP=
DMDEV=
ATTACHED=0
OLD_AFFINITY=

cleanup() {
  set +e
  echo CLEANUP_BEGIN
  [ -d "$TI" ] && echo 0 > "$TI/tracing_on"
  [ -d "$TI" ] && echo 0 > "$TI/events/enable"
  if [ "$ATTACHED" = 1 ]; then
    timeout -k 2 35 qvm-shutdown --wait "$VM" 2>/dev/null || qvm-kill "$VM" 2>/dev/null
    qvm-block detach "$VM" "dom0:${DMDEV:-$NAME}"
    sleep 2
  fi
  dmsetup remove "$NAME" 2>/dev/null || dmsetup remove --deferred "$NAME" 2>/dev/null
  [ -n "$LOOP" ] && losetup -d "$LOOP" 2>/dev/null
  rm -f "$IMG"
  if [ -d "$TI" ]; then
    rmdir "$TI"
  fi
  echo '-:h09h10_release' >> "$TR/kprobe_events" 2>/dev/null
  echo '-:h09h10_unbind' >> "$TR/kprobe_events" 2>/dev/null
  echo '-:h09h10_ack' >> "$TR/kprobe_events" 2>/dev/null
  echo '-:h09h10_alloc_entry' >> "$TR/kprobe_events" 2>/dev/null
  echo '-:h09h10_alloc_ret' >> "$TR/kprobe_events" 2>/dev/null
  if [ -n "$OLD_AFFINITY" ]; then
    taskset -cp "$OLD_AFFINITY" 119 2>/dev/null
  fi
  echo CLEANUP_DONE
}
trap cleanup EXIT

echo PREFLIGHT
qvm-check --running "$VM"
if [ -f /tmp/h09h10.trace ]; then
  mv /tmp/h09h10.trace "/tmp/h09h10-$(date +%s).trace"
fi
test ! -e "$TI"
mkdir "$TI"
trap - ERR
echo 8192 > "$TI/buffer_size_kb"
: > "$TI/trace"
echo 1 > "$TI/tracing_on"

truncate -s 256M "$IMG"
LOOP=$(losetup --find --show --read-only "$IMG")
SECTORS=$(blockdev --getsz "$LOOP")
dmsetup create "$NAME" --table "0 $SECTORS delay $LOOP 0 750"
DMDEV=$(basename "$(readlink -f "/dev/mapper/$NAME")")
echo "BACKEND loop=$LOOP dmdev=$DMDEV sectors=$SECTORS delay_ms=750"
udevadm settle
sleep 2
qvm-block list dom0 | grep "dom0:$DMDEV"
qvm-block attach --ro "$VM" "dom0:$DMDEV"
ATTACHED=1
sleep 4
DOMID=$(xl domid "$VM")
STATE=$(xenstore-read "/local/domain/$DOMID/device/vbd/$VDEV/state")
test "$STATE" = 4
qvm-run -u root -p "$VM" "lsblk -o NAME,SIZE,RO,TYPE $GUEST_DEV"
qvm-run --pass-io -u root "$VM" "cat > /root/h09h10-trigger.c && gcc -O2 -Wall -Wextra -Werror -pthread /root/h09h10-trigger.c -o /root/h09h10-trigger && echo GUEST_TRIGGER_COMPILED" < /root/h09h10-trigger.c

echo TRACE_SETUP
echo 0 > "$TI/tracing_on"
cp "$TI/trace" /tmp/h09h10-bind.trace
OLD_AFFINITY=$(taskset -pc 119 | awk -F: '{print $2}' | xargs)
taskset -cp 4 119
P0=$(xenstore-read "/local/domain/$DOMID/device/vbd/$VDEV/queue-0/event-channel")
P1=$(xenstore-read "/local/domain/$DOMID/device/vbd/$VDEV/queue-1/event-channel")
echo "GUEST_REMOTE_PORTS p0=$P0 p1=$P1"
echo 'p:h09h10_release xenbus_dev_release dev=%di' >> "$TR/kprobe_events"
echo 'p:h09h10_unbind __unbind_from_irq info=%di irq=%si xendev=+128(%di):x64 local=+100(%di):u32' >> "$TR/kprobe_events"
echo 'p:h09h10_ack lateeoi_ack_dynirq irq=+4(%di):u32' >> "$TR/kprobe_events"
echo 'p:h09h10_alloc_entry __kmalloc_noprof size=%di' >> "$TR/kprobe_events"
echo 'r:h09h10_alloc_ret __kmalloc_noprof ret=$retval' >> "$TR/kprobe_events"
echo 'size >= 513 && size <= 1024' > "$TI/events/kprobes/h09h10_alloc_entry/filter"
echo stacktrace > "$TI/events/kprobes/h09h10_alloc_entry/trigger"
echo 1 > "$TI/events/kprobes/h09h10_release/enable"
echo 1 > "$TI/events/kprobes/h09h10_unbind/enable"
echo 1 > "$TI/events/kprobes/h09h10_ack/enable"
echo 1 > "$TI/events/kprobes/h09h10_alloc_entry/enable"
echo 1 > "$TI/events/kprobes/h09h10_alloc_ret/enable"
: > "$TI/trace"
echo 1 > "$TI/tracing_on"

echo TRIGGER_BEGIN
set +e
timeout -k 2 10 qvm-run -u root -p "$VM" "nohup /root/h09h10-trigger $GUEST_DEV $VDEV none /dev/xvda /dev/xvdb > /root/h09h10-trigger.log 2>&1 < /dev/null & echo TRIGGER_LAUNCHED"
GUEST_RC=$?
set -e
sleep 15
echo 0 > "$TI/tracing_on"
cp "$TI/trace" /tmp/h09h10.trace
echo "TRIGGER_END guest_rc=$GUEST_RC trace_lines=$(wc -l < /tmp/h09h10.trace)"
python3 /root/h09h10-analyze.py /tmp/h09h10.trace /tmp/h09h10-bind.trace
echo GUEST_LOG
timeout -k 2 5 qvm-run -u root -p "$VM" "cat /root/h09h10-trigger.log" || true

echo KERNEL_WARNINGS
journalctl -k --since '-3 min' --no-pager | grep -Ei 'BUG:|WARNING:|KASAN|use.after.free|slab|xen-blkback|xenbus' | tail -80 || true
