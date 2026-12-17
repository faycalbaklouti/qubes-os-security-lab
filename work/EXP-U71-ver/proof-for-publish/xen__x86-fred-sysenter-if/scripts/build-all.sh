#!/bin/sh
# Builds everything the emulator runs need: Bochs with the MSR write counter,
# the Xen arms (Qubes OS R4.4 config from qubes-vmm-xen main) and XTF with the
# test sources under xtf/tests.  Expects these checkouts in the work directory:
# xen (xen.git), qvx (qubes-vmm-xen), xtf (xtf.git with the tests added) and
# bochs-src (Bochs).
set -eu
W=${WORK:-$(cd "$(dirname "$0")/.." && pwd)}
L=$W/logs
A=$W/arms
STG=bc0508cfb96d858aa792aa18c8bcad1c9324c4d6
mkdir -p "$L" "$A"
exec >>"$L/build-all.log" 2>&1
echo "start $(date -u +%FT%TZ)"
{ echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"; uname -a; gcc --version | head -1; } >"$L/host.txt"

build_bochs() {
  cd "$W/bochs-src/bochs"
  echo "bochs $(git log -1 --format='%H %ad' --date=short)"
  git checkout -q -- instrument/stubs
  python3 "$W/scripts/mk-msrcount-instrument.py" .
  ./configure --prefix="$W/bochs-inst" --enable-x86-64 --enable-cpu-level=6 \
      --enable-avx --enable-evex --enable-fred --enable-cet \
      --enable-protection-keys --enable-long-phy-address \
      --enable-all-optimizations --enable-pci --enable-monitor-mwait \
      --with-nogui --disable-plugins --disable-debugger --disable-docbook \
      --enable-instrumentation=instrument/stubs >"$L/bochs-configure.log" 2>&1
  grep -E 'define BX_SUPPORT_(FRED|CET) |define BX_INSTRUMENTATION ' config.h
  nice -n 10 make -j8 >"$L/bochs-make.log" 2>&1 || { tail -n 30 "$L/bochs-make.log"; echo BOCHS-BUILD-FAILED; return 1; }
  make install >"$L/bochs-install.log" 2>&1
  ls -la "$W/bochs-inst/bin/bochs"
  echo BOCHS-BUILD-DONE
}

# prepare_tree <name> <ref> <arm:stock|fix|revert>
prepare_tree() {
  name=$1 ref=$2 arm=$3
  T=$W/build/xen-$name
  git -C "$W/xen" worktree add -q --detach "$T" "$ref"
  cd "$T"
  if [ "$arm" != stock ]; then
    python3 "$W/scripts/apply-f01-fix.py" xen/arch/x86/traps.c
    git -c user.name=verifier -c user.email=verifier@localhost commit -q -am "test-only: keep RFLAGS.IF on FRED SYSENTER"
  fi
  if [ "$arm" = revert ]; then
    git -c user.name=verifier -c user.email=verifier@localhost revert --no-edit HEAD >/dev/null
  fi
}

# build_xen <name> <ref> <debug:y|n> <arm:stock|fix|revert>
build_xen() {
  name=$1 ref=$2 dbg=$3 arm=$4
  cd "$W/build/xen-$name"
  cp "$W/qvx/config" xen/.config
  if [ "$dbg" = y ]; then
    sed -i 's/^# CONFIG_DEBUG is not set$/CONFIG_DEBUG=y/' xen/.config
  fi
  nice -n 10 make -C xen olddefconfig >"$L/xen-$name-config.log" 2>&1
  grep -E '^CONFIG_DEBUG=|^# CONFIG_DEBUG is not set' xen/.config
  nice -n 10 make -C xen -j6 >"$L/xen-$name-make.log" 2>&1 || { tail -n 30 "$L/xen-$name-make.log"; echo "XEN-BUILD-FAILED $name"; return 1; }
  cp xen/xen.gz "$A/xen-$name.gz"
  cp xen/xen-syms "$A/xen-$name-syms"
  {
    echo "name $name ref $ref ($(git -C "$W/xen" rev-parse "$ref")) debug=$dbg arm=$arm"
    echo "HEAD $(git rev-parse HEAD) tree $(git rev-parse HEAD^{tree})"
    git log --format='  %h %s' -3
    echo "--- traps.c against $ref:"
    git diff "$ref" HEAD -- xen/arch/x86/traps.c
    (cd "$A" && sha256sum "xen-$name.gz" "xen-$name-syms")
  } >"$A/xen-$name.meta"
  echo "XEN-BUILD-DONE $name"
}

build_xtf() {
  cd "$W/xtf"
  echo "xtf $(git log -1 --format='%H %ad' --date=short)"
  nice -n 10 make -j8 >"$L/xtf-make.log" 2>&1 || { tail -n 30 "$L/xtf-make.log"; echo XTF-BUILD-FAILED; return 1; }
  for t in pv-sysenter-if pv-sysenter-cr0 pv-spec-entry-count example selftest pv-iopl xsa-339; do
    cp "tests/$t/test-pv64-$t" "$A/" && (cd "$A" && sha256sum "test-pv64-$t")
  done
  echo XTF-BUILD-DONE
}

git -C "$W/xen" worktree prune
for spec in "stg-stock-rel $STG stock" "stg-stock-dbg $STG stock" "stg-fix-rel $STG fix" \
            "stg-fix-dbg $STG fix" "stg-revert-rel $STG revert" "stg-revert-dbg $STG revert" \
            "r4220-stock-rel RELEASE-4.22.0 stock"; do
  # shellcheck disable=SC2086
  prepare_tree $spec
done
echo "TREES-READY"

( build_bochs ) &
( build_xtf ) &
( build_xen stg-stock-rel $STG n stock && build_xen stg-fix-rel $STG n fix && build_xen stg-revert-rel $STG n revert ) &
( build_xen stg-stock-dbg $STG y stock && build_xen stg-fix-dbg $STG y fix && build_xen stg-revert-dbg $STG y revert && build_xen r4220-stock-rel RELEASE-4.22.0 n stock ) &
wait
echo "ALL-BUILDS-END $(date -u +%FT%TZ)"
