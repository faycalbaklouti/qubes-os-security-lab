#!/bin/bash
# EXP-U20: commit both findings' fixes on upstream master (git worktree build-master), export
# them with git format-patch, build fixed binaries for master, main, release4.3 and r43fix on
# cores 0-7, and put every tree back to stock afterwards.
set -u
D=/srv/qubes-lab/runs/completion-20261212/EXP-U20
E=$D/finding-01-work
W=$D/finding-02-work
EHCI_OLD=$D/triage/ehci-0d4cd798/0001-hw-usb-hcd-ehci-reject-invalid-qTD-PID-before-usb_ep.patch
GIT="git -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com"
TARGETS="qemu-system-i386 tests/qtest/ide-test tests/qtest/usb-hcd-ehci-test"
exec >> "$D/logs/build-fixes.log" 2>&1
echo "== start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
build_copy() {  # <tree> <bin-name>
  if ! (cd "$D/build-$1/build" && taskset -c 0-7 nice -n 5 ninja -j8 $TARGETS > "$D/logs/ninja-$2.log" 2>&1); then
    echo "BUILD FAILED $2"; tail -30 "$D/logs/ninja-$2.log"; return 1
  fi
  mkdir -p "$D/bin/$2"
  cp -f "$D/build-$1/build/qemu-system-i386" "$D/build-$1/build/tests/qtest/ide-test" \
        "$D/build-$1/build/tests/qtest/usb-hcd-ehci-test" "$D/bin/$2/"
  echo "built bin/$2 $(date -u +%FT%TZ) $(cd "$D/bin/$2" && sha256sum qemu-system-i386)"
}
cd "$D/build-master" || exit 1
$GIT checkout -q -B exp-u20-ehci 20c0565dea
patch -p1 --no-backup-if-mismatch < "$EHCI_OLD"
$GIT commit -q -a -F "$E/commit-msg-ehci.txt" && echo "committed ehci $(git rev-parse HEAD)"
mkdir -p "$E/patch"; rm -f "$E/patch/"*.patch
git format-patch -q -1 -o "$E/patch/" && ls "$E/patch/"
build_copy master master-ehcifix
$GIT checkout -q -B exp-u20-dma 20c0565dea
python3 "$W/dma-helpers-fix.py" 1 system/dma-helpers.c && $GIT commit -q -a -F "$W/commit-msg-1.txt" && echo "committed dma-1 $(git rev-parse HEAD)"
build_copy master master-dmafix1
python3 "$W/dma-helpers-fix.py" 2 system/dma-helpers.c && $GIT commit -q -a -F "$W/commit-msg-2.txt" && echo "committed dma-2 $(git rev-parse HEAD)"
mkdir -p "$W/patch"; rm -f "$W/patch/"*.patch
git format-patch -q -2 -o "$W/patch/" && ls "$W/patch/"
build_copy master master-dmafix
$GIT checkout -q -B exp-u20-dma2only 20c0565dea
$GIT cherry-pick exp-u20-dma > /dev/null && echo "dma-2 alone $(git rev-parse HEAD)"
build_copy master master-dmafix2
git checkout -q --detach 20c0565dea && echo "build-master source back at $(git rev-parse HEAD)"
for t in release4.3 r43fix main; do
  cd "$D/build-$t" || continue
  for f in "$E/patch/"*.patch; do patch -p1 --no-backup-if-mismatch < "$f" || echo "APPLY FAILED $t $(basename "$f")"; done
  build_copy "$t" "$t-ehcifix"
  for f in "$E/patch/"*.patch; do patch -p1 -R -f --no-backup-if-mismatch < "$f" > /dev/null; done
  for f in "$W/patch/"*.patch; do patch -p1 --no-backup-if-mismatch < "$f" || echo "APPLY FAILED $t $(basename "$f")"; done
  build_copy "$t" "$t-dmafix"
  for f in $(ls -r "$W/patch/"*.patch); do patch -p1 -R -f --no-backup-if-mismatch < "$f" > /dev/null; done
  echo "build-$t source markers after revert: ehci=$(grep -c 'guest queued token with invalid pid' hw/usb/hcd-ehci.c) dma=$(grep -c dma_blk_unmap_tail system/dma-helpers.c)"
done
for b in "$D"/bin/*/; do printf '%-22s ehci_fix=%s dma_fix=%s\n' "$(basename "$b")" "$(grep -c 'guest queued token with invalid pid' "$b/qemu-system-i386")" "$(grep -c 'dma_blk_unmap_tail' "$b/qemu-system-i386")"; done
echo "== end $(date -u +%FT%TZ)"
touch "$D/logs/build-fixes.DONE"
