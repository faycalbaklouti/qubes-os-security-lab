#!/bin/bash
set -u
B=/srv/lanes/EXP-U67-ver/build
exec > >(tee $B/s15-builds.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
cd $B
awk '/^diff --git a\/xen\/common\/grant_table.c/{f=1} f' 5642a6055c.patch > 5642a6055c-grant_table-only.patch
rm -rf src/x-fix && cp -a src/x-4.19.6-9 src/x-fix
cd src/x-fix
patch -p1 --no-backup-if-mismatch < $B/5642a6055c-grant_table-only.patch || exit 1
python3 - <<'PY'
import re, pathlib
k = pathlib.Path('xen/common/Kconfig'); s = k.read_text()
anchor = 'config HAS_ALTERNATIVE\n'
assert anchor in s and 'HAS_GRANT_CACHE_FLUSH' not in s
k.write_text(s.replace(anchor, 'config HAS_GRANT_CACHE_FLUSH\n\tbool\n\n' + anchor, 1))
a = pathlib.Path('xen/arch/arm/Kconfig'); s = a.read_text()
anchor = '\tselect HAS_DEVICE_TREE\n'
assert anchor in s
a.write_text(s.replace(anchor, anchor + '\tselect HAS_GRANT_CACHE_FLUSH if GRANT_TABLE\n', 1))
f = pathlib.Path('xen/arch/x86/include/asm/flushtlb.h'); s = f.read_text()
start = s.index('static inline int invalidate_dcache_va_range(')
end = s.index('unsigned int guest_flush_tlb_flags(')
f.write_text(s[:start] + '\n' + s[end:])
PY
cd $B/src
diff -ru x-4.19.6-9/xen x-fix/xen > $B/backport-5642a6055c-to-4.19.6-9.diff; echo "diff lines: $(wc -l < $B/backport-5642a6055c-to-4.19.6-9.diff)"
build() {
  t=$1; dbg=$2
  cd $B/src/$t/xen
  cp $B/shipped/root/boot/xen-4.19.6.config .config
  if [ "$dbg" = y ]; then sed -i 's/^# CONFIG_DEBUG is not set/CONFIG_DEBUG=y/' .config; fi
  make -s olddefconfig XEN_TARGET_ARCH=x86_64 > $B/build-$t-$dbg.log 2>&1
  grep -E "^CONFIG_DEBUG=|^# CONFIG_DEBUG is not set" .config
  make -j16 XEN_TARGET_ARCH=x86_64 >> $B/build-$t-$dbg.log 2>&1; echo "$t debug=$dbg make-exit=$?"
  ls -la xen.gz && sha256sum xen.gz
  mkdir -p $B/out/$t-$dbg && cp xen.gz xen-syms .config $B/out/$t-$dbg/
}
rm -rf $B/src/x-dbg && cp -a $B/src/x-4.19.6-9 $B/src/x-dbg
build x-dbg y
build x-fix n
echo BUILDS-DONE
