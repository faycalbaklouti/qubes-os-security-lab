#!/bin/bash
set -u
LANE=/srv/qubes-lab/runs/completion-20261212/EXP-U42
S=$LANE/scratch
if [ -f "$S/vm/qemu.pid" ] && kill -0 "$(cat "$S/vm/qemu.pid")" 2>/dev/null; then
  python3 "$S/bin/u42-qmp.py" "$S/vm/qmp.sock" quit >/dev/null 2>&1 || kill "$(cat "$S/vm/qemu.pid")"
  sleep 5
fi
echo "u42 qemu processes left: $(ps -C qemu-system-x86_64 -o args= | grep -c 'name qubes-u42')"
du -sh "$S" 2>/dev/null
rm -f "$S"/vm/*.qcow2 "$S"/vm/*.fd "$S"/vm/qemu.pid "$S"/vm/*.sock "$S"/vm/hvc1.lock "$S"/vm/com1*.log
rm -f "$S"/uki/*.efi "$S"/uki/*.img "$S"/uki/snakeoil.key "$S"/uki/out-signed/* "$S"/uki/out-stock-gbi/*
rm -rf "$S"/uki/rpmbuild "$S"/uki/out-signed "$S"/uki/out-stock-gbi
rm -f "$S"/build/*.img "$S"/build/*.ext4 "$S"/build/*.qcow2
rm -rf "$LANE"/out-staging
rm -rf "$S"/build/dup-boot "$S"/rpms "$S"/iso "$S"/pecheck-src "$S"/pecheck-stock "$S"/pecheck-patched "$S"/pecheck-vma.patch
rm -f "$S"/logs/*.ppm
echo "after cleanup:"; du -sh "$S" "$LANE" 2>/dev/null
ls -la "$S" "$S"/vm 2>/dev/null
losetup -a 2>/dev/null | grep -c EXP-U42 || true
