# GX-misc: end-to-end tests of the two `xen` series fixes (x86/xen discontig frames, xen/gntalloc)

Both fixes were tested live on bare-metal Qubes OS 4.3.2 (Xen 4.19.6). The bug shows up with the unpatched kernel
and is gone with the patched one, and normal use is the same on both kernels. Both are split into standalone
1-patch RFC kits with test notes and `<PROOF_URL>` placeholders. Patch 3/3 (pciback) stays on hold.

| Patch | Verdict | Before (unpatched) | After (patched) |
|---|---|---|---|
| x86/xen: free the unused discontig frames array with its own order | READY, latent (low priority) | 29 of 47 race boots freed an order-1 array as order 2: 24x `BUG: Bad page state`, 3x `kernel BUG` in the page allocator + guest panic, 2x silent | 16 of 30 race boots took the same path with the right order, 0 errors |
| xen/gntalloc: fix page leak and gref_size underflow in add_grefs() | READY | each failed request leaked 1 page and undercounted by 1; after the 7th, every gntalloc allocation in the qube failed with `ENOSPC` | 40 failed requests, no leak, allocations keep working |

The x86/xen bug is latent. No in-tree caller can produce it: on x86 the only caller that grows the array never asks
for more than order 10, and the bug needs two different orders above 9. The test drives the real kernel function
from a test module. The patch text says so plainly, so a priority judge should decide whether it's worth mailing.

The gntalloc description in the original kit was too strong: a single failure wraps the count only when no other
gntalloc grefs exist. Each failure undercounts by one, and the count wraps once failures outnumber the grefs in use
(seven failures in the test qube, which had six in use by qrexec-agent). The kit text now says that.

## Blockers fixed on the way

- The shared GX kernels (KASAN on) don't boot as Xen PV or PVH guests. KASAN-free builds of the same sources and
  config were made on aws3 and installed on perf2bm as `7.4.0-rc6-gxnk{stock,patched}`, and noted in
  `GX-kernels/READY`. They are left installed for the other GX lanes.
- The guest has no `gnttab_max_frames` parameter. A per-qube libvirt override (`maxGrantFrames='16'`) shrank the
  grant table for the test qube only, and was removed afterwards.

## Host incident (perf2bm)

The first version of `install_nk.sh` unpacked the kernel tarball with `tar -C /` in dom0. That replaced the
`/lib -> usr/lib` symlink with an empty directory (lane L2 restored it at 15:11Z) and changed `/boot` to
`user:user 0775`, which I restored to `root:root 0555` (`rpm -V filesystem` is clean). The script now unpacks into a
staging directory and checks `/lib` and `/boot` before and after. Logged in `/root/e2e/SWAP.log`.

## Files (AWS `/srv/qubes-lab/runs/completion-20261212/GX-misc/`)

- `kits/xen-x86/` and `kits/xen-gntalloc/`: patch plus `recipients.txt` (gntalloc goes to the Xen maintainers only)
- `proof/xen-1/README.md`, `proof/xen-2/README.md`, `proof/kernels/README.md` with test sources, scripts and raw
  logs
- `verdicts.json`
- `raw/GX-misc/`: everything copied from perf2bm `/root/e2e/GX-misc`
