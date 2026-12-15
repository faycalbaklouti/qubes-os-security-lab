#!/bin/bash
set -euo pipefail
ACT="${1:?start|stop|status}"
VMD="/srv/e2e/u64/aem"
case "$ACT" in
  stop)
    if [ -f "$VMD/qemu.pid" ]; then
      kill "$(cat "$VMD/qemu.pid")" 2>/dev/null || true
      sleep 2
      kill -9 "$(cat "$VMD/qemu.pid")" 2>/dev/null || true
      rm -f "$VMD/qemu.pid"
    fi
    if [ -f "$VMD/swtpm.pid" ]; then
      kill "$(cat "$VMD/swtpm.pid")" 2>/dev/null || true
      rm -f "$VMD/swtpm.pid"
    fi
    ;;
  start)
    ROM="${2:?rom path}"
    LOG="${3:-$VMD/serial.log}"
    DISK="${4:-$VMD/r432.qcow2}"
    TPMDIR="${5:-/tmp/u64-aem-tpm}"
    EXTRA_NIC="${6:-}"
    ATTACH_RPMS="${7:-0}"
    "$0" stop
    mkdir -p "$TPMDIR"
    if [ ! -f "$TPMDIR/.init" ]; then
      swtpm_setup --tpm-state "$TPMDIR" --tpm2 --pcr-banks sha256 --lock-nvram >/dev/null 2>&1
      touch "$TPMDIR/.init"
    fi
    rm -f "$TPMDIR/sock" "$VMD/qmp.sock" "$VMD/hvc1.sock" "$VMD/serial.sock"
    swtpm socket --tpm2 --tpmstate dir="$TPMDIR" --flags startup-clear --terminate \
      --ctrl type=unixio,path="$TPMDIR/sock" --log file="$TPMDIR/swtpm.log",level=1 </dev/null >/dev/null 2>&1 &
    echo $! > "$VMD/swtpm.pid"
    sleep 1
    EXTRA_ARGS=()
    if [ "$ATTACH_RPMS" = "1" ]; then
      EXTRA_ARGS=(-drive "file=/srv/e2e/u64/guest/aem-rpms.img,format=raw,if=none,id=hd1,snapshot=on" -device "ide-hd,drive=hd1,bus=ide.1")
    fi
    NIC_DEV="e1000e,netdev=net0${EXTRA_NIC}"
    : > "$LOG"
    nohup qemu-system-x86_64 -name "u64-aem" \
      -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on \
      -cpu host,+vmx,+invtsc -smp 4 -m 6144 \
      -rtc base=utc -vga std \
      -bios "$ROM" \
      -drive "file=$DISK,format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap" \
      -device ide-hd,drive=hd0,bus=ide.0 "${EXTRA_ARGS[@]}" \
      -object rng-random,filename=/dev/urandom,id=rng0 -device virtio-rng-pci,rng=rng0 \
      -netdev user,id=net0 -device "$NIC_DEV" \
      -chardev socket,id=chrtpm,path="$TPMDIR/sock" -tpmdev emulator,id=tpm0,chardev=chrtpm -device tpm-tis,tpmdev=tpm0 \
      -device virtio-serial-pci \
      -chardev socket,id=hvc1,path="$VMD/hvc1.sock",server=on,wait=off -device virtconsole,chardev=hvc1,name=hvc1 \
      -chardev socket,id=ser0,path="$VMD/serial.sock",server=on,wait=off,logfile="$LOG",logappend=on -serial chardev:ser0 \
      -qmp unix:"$VMD/qmp.sock",server=on,wait=off \
      -display none </dev/null >/srv/e2e/u64/aem/qemu.err 2>&1 &
    echo $! > "$VMD/qemu.pid"
    sleep 2
    ps -p "$(cat "$VMD/qemu.pid")" -o pid,cmd --no-headers
    ;;
  status)
    ps -p "$(cat "$VMD/qemu.pid" 2>/dev/null || echo 999999)" -o pid,cmd --no-headers 2>/dev/null || echo STOPPED
    ;;
esac
