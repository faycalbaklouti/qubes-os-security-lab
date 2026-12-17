#!/bin/bash
set -euo pipefail
W=/srv/lanes/ENTRY-UPDATES-20261217-ver/tmp/k612_build
rm -rf "$W" && mkdir -p "$W"/{rpms,db,vmk,src,builds,out}
cd "$W"

cp /srv/lanes/ENTRY-UPDATES-20261217-ver/tmp/rpm_check/key.asc key.asc
rpmkeys --dbpath "$W/db" --import key.asc

BASE=https://yum.qubes-os.org/r4.3/current-testing/host/fc41/rpm
for pkg in \
  kernel-612-qubes-vm-6.12.122-1.qubes.fc41.x86_64.rpm \
  kernel-612-modules-6.12.122-1.qubes.fc41.x86_64.rpm \
  kernel-612-devel-6.12.122-1.qubes.fc41.x86_64.rpm; do
  echo "=== Fetching $pkg ==="
  curl -fsS --max-time 300 -o "rpms/$pkg" "$BASE/$pkg"
  sha256sum "rpms/$pkg"
  LC_ALL=C rpmkeys --dbpath "$W/db" --define='_pkgverify_level all' -K "rpms/$pkg"
done

echo "=== Extracting RPMs ==="
mkdir -p vmk/qv vmk/mods devel
(cd vmk/qv && rpm2cpio "$W/rpms/kernel-612-qubes-vm-6.12.122-1.qubes.fc41.x86_64.rpm" | cpio -idm --quiet)
(cd vmk/mods && rpm2cpio "$W/rpms/kernel-612-modules-6.12.122-1.qubes.fc41.x86_64.rpm" | cpio -idm --quiet)
(cd devel && rpm2cpio "$W/rpms/kernel-612-devel-6.12.122-1.qubes.fc41.x86_64.rpm" | cpio -idm --quiet)

echo "=== Files in kernel-612-qubes-vm ==="
find vmk/qv -type f -ls
echo "=== Kernel modules and devel dirs ==="
ls -ld vmk/mods/lib/modules/* devel/usr/src/kernels/*

echo "=== Extract v6.12.122 drivers/net/xen-netback from linux.git ==="
git -C /srv/lanes/ENTRY-UPDATES-20261217/scratch/linux.git archive v6.12.122 drivers/net/xen-netback | tar -x -C "$W/src"
ls -la "$W/src/drivers/net/xen-netback/"

echo "=== Check no qubes-linux-kernel stable-6.12 patch touches xen-netback ==="
ssh -o BatchMode=yes aws 'git -C /srv/qubes-lab/repos/qubes-linux-kernel grep -l "xen-netback" origin/stable-6.12 2>/dev/null || echo "NO_QUBES_NETBACK_PATCH_IN_612"'

echo "=== Fetch Claude Opus 5.5 exact fix.patch from EXP-U69 ==="
ssh -o BatchMode=yes aws 'cat /srv/qubes-lab/runs/completion-20261212/EXP-U69/finding-01/poc/harness/fix.patch' > "$W/fix.patch"
sha256sum "$W/fix.patch"

for v in ver612-widen ver612-fix-widen ver612-fix-only; do
  mkdir -p "$W/builds/$v"
  cp "$W/src/drivers/net/xen-netback/"* "$W/builds/$v/"
done

(cd "$W/builds/ver612-fix-only" && patch -p1 < "$W/fix.patch")
(cd "$W/builds/ver612-fix-widen" && patch -p1 < "$W/fix.patch")

python3 - <<'PY'
from pathlib import Path

probe_hdr = """#include <linux/delay.h>
#include <linux/rcupdate.h>
#include <linux/preempt.h>

/* Verifier-only test probe (ENTRY-UPDATES-20261217-ver): widens the
 * two-statement gap in xenvif_skb_zerocopy_complete() in preemptible
 * task context to test both mdelay and msleep on R4.3 kernel-612 (6.12.122-1).
 */
static unsigned int ver_delay_ms;
module_param(ver_delay_ms, uint, 0644);
static bool ver_use_sleep;
module_param(ver_use_sleep, bool, 0644);
static atomic_t ver_delayed_cnt = ATOMIC_INIT(0);
module_param_named(ver_delayed_cnt, ver_delayed_cnt.counter, int, 0444);
static atomic_t ver_unmapped_cnt = ATOMIC_INIT(0);
module_param_named(ver_unmapped_cnt, ver_unmapped_cnt.counter, int, 0444);

static void ver_probe_gap(struct xenvif_queue *queue)
{
\tunsigned int ms = READ_ONCE(ver_delay_ms);

\tif (!ms || !preemptible())
\t\treturn;
\tatomic_inc(&ver_delayed_cnt);
\tif (READ_ONCE(ver_use_sleep))
\t\tmsleep(ms);
\telse
\t\tmdelay(ms);
\tif (!vmalloc_to_page(&queue->dealloc_wq)) {
\t\tatomic_inc(&ver_unmapped_cnt);
\t\tpr_err("eu17v-612: queue %px unmapped before wake_up (sleep=%d preemptible=%d)\\n",
\t\t       queue, READ_ONCE(ver_use_sleep), preemptible());
\t}
}
"""

for v in ("ver612-widen", "ver612-fix-widen"):
    p = Path(f"/srv/lanes/ENTRY-UPDATES-20261217-ver/tmp/k612_build/builds/{v}/interface.c")
    s = p.read_text()
    anchor1 = "#include <linux/vmalloc.h>\n"
    anchor2 = "\tatomic_dec(&queue->inflight_packets);\n"
    assert anchor1 in s and anchor2 in s, f"anchors missing in {v}"
    s = s.replace(anchor1, anchor1 + probe_hdr, 1)
    s = s.replace(anchor2, anchor2 + "\tver_probe_gap(queue);\n", 1)
    p.write_text(s)
    print(f"Patched {v}/interface.c cleanly")
PY

diff -u "$W/src/drivers/net/xen-netback/interface.c" "$W/builds/ver612-widen/interface.c" > "$W/out/ver612-widen.diff" || true
diff -u "$W/builds/ver612-widen/interface.c" "$W/builds/ver612-fix-widen/interface.c" > "$W/out/ver612-fix-vs-widen.diff" || true
cat "$W/out/ver612-fix-vs-widen.diff"

KDIR=$(echo "$W"/devel/usr/src/kernels/*)
echo "KDIR=$KDIR"
echo "=== Building 3 modules inside host-fc41 container ==="
podman run --rm -v "$W:$W:Z" registry.gitlab.com/qubesos/docker-images/host-fc41:latest bash -c "
set -euo pipefail
gcc --version | head -1
for v in ver612-widen ver612-fix-widen ver612-fix-only; do
  echo '--- building' \$v '---'
  make -C $KDIR M=$W/builds/\$v modules -j4 2>&1 | grep -vE 'Skipping BTF|^\s*$' || true
  cp $W/builds/\$v/xen-netback.ko $W/out/\$v.ko
done
"

for v in ver612-widen ver612-fix-widen ver612-fix-only; do
  echo "=== $v.ko ==="
  ls -la "$W/out/$v.ko"
  strings "$W/out/$v.ko" | grep '^vermagic=' | head -1
  sha256sum "$W/out/$v.ko"
done

echo "=== Building Qubes-format modules.img for 6.12.122-1.fc41 ==="
KVER=$(basename "$W"/vmk/mods/lib/modules/*)
VDIR=$(echo "$W"/vmk/qv/var/lib/qubes/vm-kernels/*)
echo "KVER=$KVER VDIR=$VDIR"
MROOT="$W/modroot"
rm -rf "$MROOT" && mkdir -p "$MROOT"
cp -a "$W/vmk/mods/lib/modules/$KVER" "$MROOT/$KVER"
rm -f "$MROOT/$KVER/build"
cp "$VDIR/vmlinuz" "$MROOT/vmlinuz"
cp "$VDIR/initramfs" "$MROOT/initramfs"
size=$(du -sk --apparent-size "$MROOT" | awk '{print $1}')
size=$(( size * 125 / 100 ))
echo "modules.img initial size=${size}K"
mkfs.ext3 -q -F -Enum_backup_sb=0,root_owner=0:0,no_copy_xattrs -d "$MROOT" "$W/out/modules.img" "$size"
e2fsck -pDfE optimize_extents -- "$W/out/modules.img" >/dev/null || true
resize2fs -fM -- "$W/out/modules.img" >/dev/null
e2fsck -pDfE optimize_extents -- "$W/out/modules.img" >/dev/null || true
cp "$VDIR/vmlinuz" "$VDIR/initramfs" "$VDIR/default-kernelopts-common.txt" "$VDIR/memory-hotplug-supported" "$W/out/"
ls -lh "$W/out/"
echo "BUILD_612_OK"
