# Linux xen-netfront and xen-netback fixes: tests on bare-metal Qubes OS (12 Dec 2026)

Two small fixes for the Linux Xen network drivers, each tested before and after on bare-metal Qubes OS 4.3.2 (Xen 4.19.6). One throwaway PVH guest ran xen-netback as the network VM for another running xen-netfront. With the fixes, the frontend accepted no fragment past its page and the backend rejected a bogus control-ring index at once. Normal use was the same on both kernels.

Both fixes were mailed as `[RFC PATCH net]` on 12 December 2026 to the Xen and netdev maintainers, with xen-devel, netdev and security@xenproject.org in Cc.

## Result

| Patch | Unpatched | Patched |
|---|---|---|
| xen-netfront: do not read RX responses twice | the frontend accepted 27 fragments that end past their page | 0 out-of-page fragments in a comparable run |
| xen-netback: check the control ring producer index | one bogus event cost 26.3 s of CPU, 29 s wall time | rejected at once, 0 CPU ticks, networking still works |

In the netfront run, the backend rewrites continuation RX slots after publishing them, and the 27 fragments had `off=4000 size=3000` (`off+size=7000 > PAGE_SIZE`). The comparable patched run rewrote 9084 slots and checked 19994 fragments. The netback event had `req_prod = req_cons + 4294000000`, and the backend's control IRQ thread (SCHED_FIFO) handled all 4.29 billion bogus requests. The patched netback rejected the request range with `Impossible number of control requests`.

Each fix has its own record: [xen-netfront-1/README.md](xen-netfront-1/README.md) and [xen-netback-1/README.md](xen-netback-1/README.md). The raw logs are listed [below](#raw-material).

## Normal use

These checks gave the same results on both kernels, and neither guest's console had a BUG, WARNING or Oops line:

- ping, including 8000-byte multi-slot pings;
- a 100 MiB HTTP download checked with sha256;
- a restart of both guests;
- vif unbind/bind in the frontend;
- one valid control-ring request.

## How the misbehaving peer was simulated

Small test modules were loaded only in the throwaway guests (`scripts/test-modules/`).

- `nb_rx_racer.ko` runs in the backend guest and rewrites RX responses after xen-netback has published them.
- `nf_rx_probe.ko` is a read-only kprobe in the frontend guest that checks every received fragment.
- `nf_ctrl_fault.ko` runs in the frontend guest. It sets up a netif control ring (Linux xen-netfront has none) and then writes a bogus `req_prod`.

## Kernels and guests

Stock is torvalds/linux `c7e6e95444f8`. The patched build is the same tree plus these two patches and five other Xen driver fixes in other files (xen-blkfront x2, xen-blkback, x86/xen, gntalloc). Both use the same config (`kernel/`), with kmemleak and DEBUG_VM on. KASAN is off, because the KASAN builds did not boot as Xen guests. KSM (Linux memory page merging) was off in dom0. The guests are PVH, with 2 vCPUs and 2000 MB, on template fedora-44-xfce.

[FRESHNESS.md](FRESHNESS.md): as of 12 Dec 2026, both patches still apply to torvalds/linux master, net.git and net-next.git main, and xen/tip.git linux-next, and the bugs are still present there. They don't touch the code changed by XSA-544 or XSA-546, or by the xen-blkfront/blkback/gntalloc/x86 and earlier xen-netback RFCs.

## Raw material

- `logs/<case>-<variant>/`: transcript, both guests' Xen console logs and dmesg, `xl list`.
- `logs/run-*.out`: run order and exit codes.
- `scripts/`: the exact scripts.
- `patches/`: the patches as tested.

Models used: tests by Kimi K3.1 Pro and Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
