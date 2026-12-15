set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
XTF="$LANE/xtf"

# Keep ap1_msix_mmio_hammer 100% in-hypervisor (msixtbl_read + msixtbl_write with MASKBIT=1 -> zero QEMU BQL exit!)
python3 - << 'PYM'
p = "/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf/tests/xke2e-msix-race/main.c"
t = open(p).read()
old = """        uint32_t cur = *vctrl;            /* msixtbl_read()  -> msixtbl_addr_to_desc() */
        sink ^= cur;
        *vctrl = 1U;                      /* msixtbl_write() -> msixtbl_addr_to_desc() */
        *vctrl = 0U;                      /* msixtbl_write() -> msixtbl_addr_to_desc() */
        mmio_ops += 3;"""
new = """        uint32_t cur = *vctrl;            /* msixtbl_read()  -> msixtbl_addr_to_desc() (100% in-Xen!) */
        sink ^= cur;
        *vctrl = 1U;                      /* msixtbl_write() -> msixtbl_addr_to_desc() (100% in-Xen!) */
        mmio_ops += 2;"""
if old in t:
    t = t.replace(old, new, 1)
t = t.replace("#define TOGGLE_ITERS   1500U", "#define TOGGLE_ITERS   2500U")
open(p, "w").write(t)
PYM

make -C "$XTF" -j6 >/dev/null
rsync -az -e "ssh -i $LANE/sync_key -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null" \
  "$XTF/tests/xke2e-msix-race" \
  ubuntu@<host-ip>:/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf/tests/
echo "Rebuilt and synced in-hypervisor xke2e-msix-race!"
