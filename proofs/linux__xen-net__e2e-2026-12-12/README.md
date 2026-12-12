# Linux xen-netfront and xen-netback fixes: end-to-end test record (12 Dec 2026)

Two small Linux Xen network driver fixes, each tested on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) with a
pair of throwaway PVH guests: one guest runs xen-netback and is the network VM of the other, which runs
xen-netfront. Each fix was tested before and after, plus a normal-use regression run on both kernels.

| Patch | Unpatched (torvalds/linux `c7e6e95444f8`) | Patched | Record |
|---|---|---|---|
| xen-netfront: do not read RX responses twice | backend rewrites continuation RX slots after publishing them: the frontend accepted 27 fragments with `off=4000 size=3000` (`off+size=7000 > PAGE_SIZE`) | 0 out-of-page fragments in a comparable run (9084 slots rewritten, 19994 fragments checked) | [xen-netfront-1/README.md](xen-netfront-1/README.md) |
| xen-netback: check the control ring producer index | one event with `req_prod = req_cons + 4294000000`: the backend's control IRQ thread (SCHED_FIFO) handled all 4.29 billion bogus requests, 26.3 s of CPU, 29 s wall time | request range rejected at once, `Impossible number of control requests`, 0 CPU ticks, networking still works | [xen-netback-1/README.md](xen-netback-1/README.md) |

Normal use (ping including 8000-byte multi-slot pings, a 100 MiB HTTP download checked with sha256, restart of
both guests, vif unbind/bind in the frontend, one valid control-ring request) gave the same results on both
kernels, with no BUG, WARNING or Oops lines in either guest's console.

How the misbehaving peer was simulated: small test modules, loaded only in the throwaway guests
(`scripts/test-modules/`). `nb_rx_racer.ko` runs in the backend guest and rewrites RX responses after
xen-netback has published them; `nf_rx_probe.ko` is a read-only kprobe in the frontend guest that checks every
received fragment; `nf_ctrl_fault.ko` runs in the frontend guest, sets up a netif control ring (Linux
xen-netfront has none) and then writes a bogus `req_prod`. Nothing was loaded in dom0.

Kernels: stock is torvalds/linux `c7e6e95444f8`. The patched build is the same tree plus these two patches and
five other Xen driver fixes in other files (xen-blkfront x2, xen-blkback, x86/xen, gntalloc). Same config for
both (`kernel/`), KASAN off (the KASAN builds did not boot as Xen guests), kmemleak and DEBUG_VM on. KSM was off
in dom0. Guests: PVH, 2 vCPUs, 2000 MB, template fedora-44-xfce.

[FRESHNESS.md](FRESHNESS.md): both patches still apply to, and the bugs are still present in, torvalds/linux
master, net.git and net-next.git main, and xen/tip.git linux-next as of 12 Dec 2026. They don't touch the code
changed by XSA-544 or XSA-546, or by the xen-blkfront/blkback/gntalloc/x86 and earlier xen-netback RFCs.

Raw material: `logs/<case>-<variant>/` (transcript, both guests' Xen console logs and dmesg, `xl list`),
`logs/run-*.out` (run order and exit codes), `scripts/` (the exact scripts), `patches/` (the patches as tested).
