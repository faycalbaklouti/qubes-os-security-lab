#!/bin/bash
# EXP-U20 verification builds on cores 0-7 of aws2:
#  1. put build-main and build-r43fix back to stock (revert the in-place EHCI patch),
#  2. build stock qemu-system-i386 + tests/qtest/{ide-test,usb-hcd-ehci-test} for release4.3, r43fix, main,
#  3. ASan/UBSan build of upstream QEMU master 20c0565dea (v11.2.0-rc4) in a git worktree.
set -u
D=/srv/qubes-lab/runs/completion-20261212/EXP-U20
exec >> "$D/logs/verify-build.log" 2>&1
echo "== start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
P=$D/triage/ehci-0d4cd798/0001-hw-usb-hcd-ehci-reject-invalid-qTD-PID-before-usb_ep.patch
for b in main r43fix; do
  cd "$D/build-$b"
  if patch -p1 -R --dry-run --batch < "$P" > /dev/null 2>&1; then
    patch -p1 -R --batch < "$P" && echo "reverted EHCI patch in build-$b"
  else
    echo "EHCI patch was not applied in build-$b"
  fi
done
for b in release4.3 r43fix main; do
  cd "$D/build-$b/build"
  if taskset -c 0-7 nice -n 5 ninja -j8 qemu-system-i386 tests/qtest/ide-test tests/qtest/usb-hcd-ehci-test > "$D/logs/ninja-verify-$b.log" 2>&1; then
    echo "built stock $b $(date -u +%FT%TZ)"
  else
    echo "BUILD FAILED $b"; tail -30 "$D/logs/ninja-verify-$b.log"
  fi
  mkdir -p "$D/bin/$b-stock"
  cp -f qemu-system-i386 tests/qtest/ide-test tests/qtest/usb-hcd-ehci-test "$D/bin/$b-stock/"
  (cd "$D/bin/$b-stock" && sha256sum *)
done
cd "$D/src/qemu-upstream"
git worktree add --detach "$D/build-master" 20c0565dea && echo "worktree build-master at $(git -C "$D/build-master" rev-parse HEAD)"
cd "$D/build-master"
if grep -q "option('sanitizers'" meson_options.txt; then SAN="--enable-sanitizers"; else SAN="--enable-asan --enable-ubsan"; fi
mkdir -p build && cd build
if CC=clang CXX=clang++ ../configure --target-list=i386-softmmu $SAN --disable-werror --disable-docs \
     --disable-tools --disable-guest-agent --enable-slirp --disable-xen > "$D/logs/configure-master.log" 2>&1; then
  echo "configured master ($SAN) $(date -u +%FT%TZ)"
  if taskset -c 0-7 nice -n 5 ninja -j8 qemu-system-i386 tests/qtest/ide-test tests/qtest/usb-hcd-ehci-test > "$D/logs/ninja-master.log" 2>&1; then
    echo "built master $(date -u +%FT%TZ)"
    mkdir -p "$D/bin/master-stock"
    cp -f qemu-system-i386 tests/qtest/ide-test tests/qtest/usb-hcd-ehci-test "$D/bin/master-stock/"
    (cd "$D/bin/master-stock" && sha256sum *)
  else
    echo "BUILD FAILED master"; tail -40 "$D/logs/ninja-master.log"
  fi
else
  echo "CONFIGURE FAILED master"; tail -40 "$D/logs/configure-master.log"
fi
echo "== end $(date -u +%FT%TZ)"
touch "$D/logs/verify-build.DONE"
