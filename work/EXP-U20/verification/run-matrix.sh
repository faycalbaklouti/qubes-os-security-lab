#!/bin/bash
# EXP-U20: every reproducer, control and regression test on stock and fixed builds (cores 0-7).
set -u
D=/srv/qubes-lab/runs/completion-20261212/EXP-U20
W=$D/finding-02-work; E=$D/finding-01-work; R=$D/results
mkdir -p $R/f01 $R/f02 $R/regression
exec > $R/matrix.log 2>&1
echo "== start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
IDE1="-machine pc -nodefaults -drive file=null-co://,file.read-zeroes=on,if=none,format=raw,id=d0 -device ide-hd,drive=d0,bus=ide.0,unit=0"
IDE2="$IDE1 -drive file=null-co://,file.read-zeroes=on,file.latency-ns=5000000000,if=none,format=raw,id=d1 -device ide-hd,drive=d1,bus=ide.1,unit=0"
EHCI="-machine pc -nodefaults -device usb-ehci,id=ehci -device usb-tablet,bus=ehci.0"
summ() {  # <out-file> <rc>
  local f=$1 rc=$2 vals key
  vals=$(grep -E '^> inb ' -A1 "$f" | grep -oE '< OK 0x[0-9a-f]+' | sed 's/< OK //' | tr '\n' ' ')
  key=$(grep -aoE "Assertion .{0,70} failed|no reply within [0-9]+ s to command [0-9]+ \([^)]*\)|ERROR: [A-Za-z]+Sanitizer: [a-z-]+|runtime error: .{0,60}|processing error - resetting ehci HC" "$f" | head -1)
  local stack; stack=$(grep -oE 'in (bdrv_aio_cancel|ide_bus_reset|ide_cancel_dma_sync|usb_ep_get) ' "$f" | sort -u | tr '\n' ' ')
  printf '%-58s rc=%-3s inb=[%s] %s %s\n' "$(basename "$f" .txt)" "$rc" "$vals" "$key" "$stack"
}
for v in release4.3-stock release4.3-dmafix r43fix-stock r43fix-dmafix main-stock main-dmafix master-stock master-dmafix master-dmafix1 master-dmafix2; do
  for s in dma-control-ram dma-stall dma-reset-hang dma-bmstop-assert; do
    $W/run-qtest.sh $v $W/$s.qtest $R/f02/$s.on-$v.txt $IDE1; summ $R/f02/$s.on-$v.txt $?
  done
  for s in dma-race-reset dma-race-bmstop; do
    $W/run-qtest.sh $v $W/$s.qtest $R/f02/$s.on-$v.txt $IDE2; summ $R/f02/$s.on-$v.txt $?
  done
done
for v in release4.3-stock release4.3-ehcifix r43fix-stock r43fix-ehcifix main-stock main-ehcifix master-stock master-ehcifix; do
  for s in ehci-control-in-ep1 ehci-setup-ep1 ehci-reserved-pid-ep1; do
    $W/run-qtest.sh $v $E/$s.qtest $R/f01/$s.on-$v.txt $EHCI; summ $R/f01/$s.on-$v.txt $?
  done
done
echo "== QEMU's own qtests (TAP), QTEST_QEMU_BINARY='<binary> -L <pc-bios>'"
for v in release4.3-stock release4.3-ehcifix release4.3-dmafix r43fix-stock r43fix-ehcifix r43fix-dmafix main-stock main-ehcifix main-dmafix master-stock master-ehcifix master-dmafix; do
  case "$v" in master-*) PCB=$D/build-master/pc-bios;; *) PCB=$D/build-${v%%-*}/pc-bios;; esac
  for t in usb-hcd-ehci-test ide-test; do
    case "$v:$t" in *-dmafix:usb-hcd-ehci-test|*-ehcifix:ide-test) continue;; esac
    o=$R/regression/$t.on-$v.txt
    ( cd $R/regression && export QTEST_QEMU_BINARY="$D/bin/$v/qemu-system-i386 -L $PCB" ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=suppressions=$D/ubsan.supp; echo "# host=$(hostname) date=$(date -u +%FT%TZ) QTEST_QEMU_BINARY=$QTEST_QEMU_BINARY test=bin/$v/$t"; taskset -c 0-7 timeout 900 $D/bin/$v/$t --tap -k ) > $o 2>&1
    rc=$?
    printf '%-40s rc=%s ok=%s not_ok=%s skip=%s plan=%s\n' "$t.on-$v" $rc "$(grep -c '^ok ' $o)" "$(grep -c '^not ok ' $o)" "$(grep -c '# SKIP' $o)" "$(grep -m1 -oE '^1\.\.[0-9]+' $o)"
  done
done
echo "== end $(date -u +%FT%TZ)"
touch $R/matrix.DONE
