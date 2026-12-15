# GX-blk: end-to-end tests of the xen-blkfront and xen-blkback RFC patches

All three patches were tested on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) with two throwaway PVH qubes. Each one
fixes a crash or warning that a peer domain can trigger at will. All three are READY to send. Nothing was sent.

| Patch | Unpatched (c7e6e95444f8) | Patched | Verdict |
|---|---|---|---|
| xen-blkfront 1/2: no re-setup of a closed device | backend writes state 5 then 4: `kernel BUG at drivers/block/xen-blkfront.c:1903!`, panic | frontend keeps running, stays Closed | READY |
| xen-blkfront 2/2: no reconnect after an error | bogus rsp_prod, then state 4: `kernel BUG at drivers/block/xen-blkfront.c:1083!`, panic | device stays disabled, qube keeps running, detach and re-attach work | READY |
| xen-blkback 1/1: ring active only after setup | frontend says Initialised without event-channel, or with an unmappable ring-ref: `WARNING: drivers/block/xen-blkback/xenbus.c:338` | same error message, no WARNING, device released on detach, kmemleak 0 | READY |

Normal use (mkfs, 32 MiB write/read with sha256, detach/re-attach, online grow/shrink, frontend restart with a
persistent attachment) passed on both kernels with no BUG/WARNING lines. The blkfront 1/2 crash and the blkback
warning also reproduce on the kernel Qubes ships today (6.18.64), which shows these are live bugs on current systems.

Things to know:
- The shared KASAN kernels don't boot as Xen guests (triple fault in `xen_pvh_init`). The tests used GX-misc's
  non-KASAN rebuilds `7.4.0-rc6-gxnk{stock,patched}` (same sources and config, minus KASAN). The smoke result was added to `GX-kernels/READY`.
- One change to the blkback test plan: `module_blacklist=xen_blkfront` would stop the frontend qube from booting,
  because its own root disk needs blkfront. `echo 0 > /sys/bus/xen/drivers_autoprobe` before the attach gives the same control.
- blkfront 2/2: Qubes backends are untrusted (bounce buffers), so the crash hit was the `info->gd` BUG_ON, not the
  `indirect_pages` one. The kit says so.
- blkfront 1/2: after the 5->4 writes, the first `qvm-block detach` times out because the test left the backend's
  state node at 4. That is backend-side and outside the frontend's control. Once the backend writes 6 again, detach
  and re-attach work.
- XSA-544: no overlap. Both XSA-544 Linux fixes are already in c7e6e95444f8, which is current master and the base
  that was tested and will be sent against. The three patches git-am cleanly on it (`proof/XSA544-CHECK.md`).

Kit changes: blkfront is now a 0/2 + 1/2 + 2/2 series with `Fixes: c31ecf6c126d` on 1/2 (old 3/3 dropped).
blkback is a standalone `[RFC PATCH]` with Arianna Avanzini removed from Cc. Every patch has the no-Signed-off-by and
AI-assistance note plus a testing note below `---`, with the verbatim before/after lines and `<PROOF_URL>`. The diffs
are byte-identical to the tested ones, and checkpatch shows 0 errors. Its only warnings are "unknown commit id",
caused by the shallow checkout; the three Fixes ids were checked on GitHub.

Paths (AWS, `/srv/qubes-lab/runs/completion-20261212/GX-blk/`): `proof/xen-blkfront-1/`, `proof/xen-blkfront-2/`,
`proof/xen-blkback-1/` (README + logs + scripts), `proof/XSA544-CHECK.md`, `proof/discarded-runs/`, `kits/xen-blkfront/`,
`kits/xen-blkback/`, `verdicts.json`, `raw/` (everything from perf2bm `/root/e2e/GX-blk`).
