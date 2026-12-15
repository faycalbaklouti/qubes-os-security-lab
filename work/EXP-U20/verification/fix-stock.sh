#!/bin/bash
# Relabel the binaries that carry the EHCI fix and rebuild true stock ones (cores 0-7).
set -u
D=/srv/qubes-lab/runs/completion-20261212/EXP-U20
P=$D/triage/ehci-0d4cd798/0001-hw-usb-hcd-ehci-reject-invalid-qTD-PID-before-usb_ep.patch
MARK='guest queued token with invalid pid'
exec >> "$D/logs/verify-build.log" 2>&1
echo "== fix-stock start $(date -u +%FT%TZ)"
for b in main r43fix; do
  rm -rf "$D/bin/$b-ehcifix"; mv "$D/bin/$b-stock" "$D/bin/$b-ehcifix"
  echo "bin/$b-ehcifix: fix string count $(grep -c "$MARK" "$D/bin/$b-ehcifix/qemu-system-i386")"
  cd "$D/build-$b"
  if grep -q "$MARK" hw/usb/hcd-ehci.c; then
    patch -p1 -R -f --no-backup-if-mismatch < "$P" && echo "reverted EHCI fix in build-$b source"
  fi
  echo "build-$b source fix string count: $(grep -c "$MARK" hw/usb/hcd-ehci.c)"
  cd build
  taskset -c 0-7 nice -n 5 ninja -j8 qemu-system-i386 tests/qtest/ide-test tests/qtest/usb-hcd-ehci-test > "$D/logs/ninja-verify-$b-stock.log" 2>&1 && echo "rebuilt stock $b $(date -u +%FT%TZ)" || { echo "BUILD FAILED $b"; tail -20 "$D/logs/ninja-verify-$b-stock.log"; }
  mkdir -p "$D/bin/$b-stock"
  cp -f qemu-system-i386 tests/qtest/ide-test tests/qtest/usb-hcd-ehci-test "$D/bin/$b-stock/"
  echo "bin/$b-stock: fix string count $(grep -c "$MARK" "$D/bin/$b-stock/qemu-system-i386")"
  (cd "$D/bin/$b-stock" && sha256sum *)
done
echo "== fix-stock end $(date -u +%FT%TZ)"
