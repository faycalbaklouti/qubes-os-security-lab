#!/bin/bash
set -euo pipefail
W=/srv/lanes/EXP-U56-ver/work
mkdir -p "$W/arms" "$W/build-logs"

build_xen() {
  local wt=$1 name=$2
  echo "=== Building $name in $wt ==="
  cd "$wt/xen"
  cp "$W/qubes-4.22.config" .config
  make XEN_TARGET_ARCH=x86_64 olddefconfig </dev/null >"$W/build-logs/$name-cfg.log" 2>&1
  nice -n 10 make -j8 XEN_TARGET_ARCH=x86_64 >"$W/build-logs/$name-make.log" 2>&1
  cp xen.gz "$W/arms/xen-$name.gz"
  sha256sum "$W/arms/xen-$name.gz"
}

build_xen "$W/wt-422" "4.22.0-stock"
objdump -d --disassemble=handle_eretu_event "$W/wt-422/xen/xen-syms" > "$W/build-logs/disasm-4.22.0-stock.txt" 2>&1 || true

python3 - <<'PY'
p = "/srv/lanes/EXP-U56-ver/work/wt-422/xen/arch/x86/traps.c"
s = open(p).read()
old = "*cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs);"
new = "*cpu_regs_fred_info(gregs) = *cpu_regs_fred_info(regs);"
assert s.count(old) == 1, f"expected 1 occurrence, got {s.count(old)}"
open(p, "w").write(s.replace(old, new, 1))
PY
git -C "$W/wt-422" diff > "$W/arms/fixed-test-only.diff"
build_xen "$W/wt-422" "4.22.0-fixed"
objdump -d --disassemble=handle_eretu_event "$W/wt-422/xen/xen-syms" > "$W/build-logs/disasm-4.22.0-fixed.txt" 2>&1 || true

git -C "$W/wt-422" checkout -- xen/arch/x86/traps.c
git -C "$W/wt-422" diff --quiet
build_xen "$W/wt-422" "4.22.0-reverted"

build_xen "$W/wt-staging" "staging-stock"
objdump -d --disassemble=handle_eretu_event "$W/wt-staging/xen/xen-syms" > "$W/build-logs/disasm-staging-stock.txt" 2>&1 || true

echo "ALL-XEN-BUILDS-DONE"
sha256sum "$W/arms"/xen-*.gz
