#!/bin/sh
set -eu
BASE=/srv/qubes-lab/runs/completion-20261212/EXP-U71
W=$BASE/bochs-work
mkdir -p "$W/bins"

# 1. Build Bochs with FRED + CET
sh "$BASE/bochs-build.sh" >"$W/bochs-build.out" 2>&1 &
PID_BOCHS=$!

# 2. Build unmodified stock Xen RELEASE-4.22.0 (release + debug!) and upstream-staging (release)
build_xen() {
  name=$1
  debug=$2
  outname=$3
  B="$W/build-$outname"
  rm -rf "$B"
  mkdir -p "$B"
  tar -xzf "$BASE/$name.tar.gz" -C "$B" --strip-components=1
  cp "$BASE/qubes-main-config" "$B/xen/.config"
  if [ "$debug" = "y" ]; then
    sed -i 's/^# CONFIG_DEBUG is not set/CONFIG_DEBUG=y/' "$B/xen/.config"
  fi
  nice -n 10 make -C "$B/xen" XEN_TARGET_ARCH=x86_64 olddefconfig >"$W/build-$outname.log" 2>&1
  nice -n 10 make -C "$B/xen" XEN_TARGET_ARCH=x86_64 -j8 xen.gz >>"$W/build-$outname.log" 2>&1
  cp "$B/xen/xen.gz" "$W/bins/$outname.gz"
  cp "$B/xen/xen-syms" "$W/bins/$outname-syms"
  cp "$B/xen/.config" "$W/bins/$outname.config"
  echo "XEN-BUILT $outname sha256=$(sha256sum "$W/bins/$outname.gz" | cut -d' ' -f1)"
}

build_xen xen-4.22.0 n xen-4.22.0-stock-rel &
PID_X1=$!
build_xen xen-4.22.0 y xen-4.22.0-stock-dbg &
PID_X2=$!
build_xen xen-staging n xen-staging-stock-rel &
PID_X3=$!

FAIL=0
wait $PID_BOCHS || { echo "FAIL bochs"; tail -n 20 "$W/bochs-build.out"; FAIL=1; }
wait $PID_X1 || { echo "FAIL x1"; tail -n 20 "$W/build-xen-4.22.0-stock-rel.log"; FAIL=1; }
wait $PID_X2 || { echo "FAIL x2"; tail -n 20 "$W/build-xen-4.22.0-stock-dbg.log"; FAIL=1; }
wait $PID_X3 || { echo "FAIL x3"; tail -n 20 "$W/build-xen-staging-stock-rel.log"; FAIL=1; }
if [ "$FAIL" = "0" ]; then
  echo "ALL-BUILDS-DONE"
else
  echo "ALL-BUILDS-FAILED"
  exit 1
fi
