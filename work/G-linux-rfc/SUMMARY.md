# Lane G: unsent Linux fixes, verified against current mainline

Base: `torvalds/linux` master `c7e6e95444f8ce006354c276220cbcf1948d086a` (fetched 12 Dec 2026). None of the
touched files changed between the 10 Dec check (`07aa4b02beee`) and this commit. No mail was sent.

## Bottom line

- 27 tracker fixes checked. 16 of them are in 6 send-ready RFC kits (15 patches). 11 are on HOLD. None
  was DROPped as a whole, but several had parts removed (listed below).
- Every fix in the kits still applies to mainline. Each is one fix per patch with a checked `Fixes:` tag.
  `checkpatch.pl --strict --no-signoff` reports 0/0/0, `git am` onto the base is clean, and the touched
  objects build with `W=1 KCFLAGS=-Werror` at every commit (`logs/build-W1.log`).
- 7 fixes moved from source or model evidence to a deterministic harness. The harness compiles the real
  kernel functions verbatim from the tree under ASan/UBSan. Each test fails on the base and passes with the
  patch. Nothing was run in a live kernel: the lab dom0 command timed out, so no live test was attempted.
- Two kits (`xen-netfront` 1/2 and `xen-netback`) fix frontend/backend isolation bugs. The Xen security
  team has handled bugs of that kind as XSAs, so the orchestrator should decide whether they go to
  `security@xenproject.org` first. Two privcmd items (HOLD) look like XSA-487 variants and should not go
  out as public RFCs from this lane.

## Not yet sendable under the 2026-12-12 end-to-end rule

The new rule needs an end-to-end run for every mailed patch: the patched kernel booted in its real
environment, the real scenario before and after, plus regression checks. The key before/after output also
goes into the mail. None of these kits has had an end-to-end run. My one lab dom0 command timed out, and
this lane did not boot a patched kernel in a nested Xen VM.

The kits are complete in every other way. Each mail now carries an excerpt of the harness before/after
output (sanitizer addresses trimmed). The planned end-to-end test for each series is in `verdicts.json`
(`e2e_plan`). Until those runs are done, hold the kits, or send them only as RFCs that say plainly what is
untested.

## Kits (`kits/<series>/`: patches, cover letter, `recipients.txt`, `checkpatch.log`, `git-am.log`)

| Series | Patches | From tracker | Evidence | Verdict |
|---|---|---|---|---|
| `usbip` (linux-usb, Greg/Shuah/Valentina) | 1 stub_rx unlink UAF, 2 submit loop UAF read, 3 alloc-failure cleanup, 4 vhci unlinked URBs never given back | S3-01-K1, p2/0002, p2/0004, p2/0005 | harness: `logs/harness-usbip-stub.log`, `logs/harness-vhci-unlink.log` | SEND (3/4 SEND_LOW) |
| `xen-netfront` (`[RFC PATCH net]`) | 1 RX response single fetch, 2 ring ref init | 11329a (single-fetch part), p2/0012 | 1: harness `logs/harness-netfront-rx.log`; 2: source | SEND / SEND_LOW |
| `xen-netback` (`[RFC PATCH net]`) | control ring `req_prod` overflow check | s3/0001 (overflow part only) | harness `logs/harness-netback-ctrl.log` | SEND |
| `xen-blkfront` (xen-devel, linux-block) | 1 no re-setup after close (BUG_ON), 2 no re-connect after error (BUG_ON), 3 ring ref init | p2/0009, p2/0010, p2/0011 | source | SEND / SEND / SEND_LOW |
| `xen-blkback` (xen-devel, linux-block) | 1 ring active only after setup (frontend-triggered WARN in dom0), 2 clear stale `xenblkd` | s3/0007 (split in two) | source | SEND_LOW |
| `xen` (Juergen's tree + x86) | 1 `alloc_discontig_frames()` wrong free order, 2 gntalloc `add_grefs()` undo underflow/leak, 3 pciback AER wait queue | p2/0013, s3/0005, p2/0007 | 1, 2: harness `logs/harness-x86xen-discontig.log`, `logs/harness-gntalloc.log`; 3: source | SEND / SEND_LOW / SEND_LOW |

Who can trigger them in Qubes OS:

- usbip 1-2: the qube a USB device is attached to (the usbip client) causes a use-after-free in the
  sys-usb kernel.
- usbip 4: a stalled or compromised sys-usb hangs USB in the client qube. A normal detach can hit it too.
- netfront 1: a compromised net qube (sys-net, sys-firewall or a VPN qube) makes the client qube's kernel
  read past an RX page. A leak of that memory back to the net qube is plausible but NOT shown.
- netback: any connected qube makes netback in its net qube process 2^32-1 control requests from one
  event. This is availability only.
- blkfront 1-2: a qube that exports a block device with `qvm-block` (for example sys-usb) can crash the
  receiving qube's kernel with xenstore writes. This is availability only.
- blkback 1: any qube makes dom0 log a WARN. It becomes a crash only with `panic_on_warn`.
- The rest are functional or error-path bugs with no cross-qube attacker. `p2/0013` is a real allocator
  corruption in PV kernels, and Qubes dom0 is PV.

Cover letters and notes say plainly what was tested and what was not, ask a maintainer to take each change
over and sign it off, and say the change was prepared with an AI coding assistant. There is no
`Signed-off-by:`. `recipients.txt` drops `konrad.wilk@oracle.com` (bounces) and the defunct
novell/citrix/tycho/oracle addresses that the `Fixes:` authors bring in.
`kits/usbip/stacking-with-v2.log`: this series and the mailed usbip v2 series apply on top of each other
in both orders.

## Parts removed from kept fixes

- 11329a: the XDP bounds hunk and `READ_ONCE(rsp_prod)` were removed. They are a separate change that
  alters XDP semantics, and Qubes does not use XDP on netfront.
- s3/0001: the disconnect reordering was removed. The `ctrl_irq` part is already fixed by
  `d369d8cad458`; the rest is unproven.
- S3-01-K1: the "skip an already-unlinking priv" hunk was removed. It only hurts the client itself.
- s3/0005: rebased. Mainline already made the counters unsigned (`51d111301a3a`), so the `__del_gref()`
  hunk is no longer needed.

## HOLD (what is missing)

| Item | Why held |
|---|---|
| 11329b blkfront cleanup | Partly fixed upstream (`5d72720365f9`). The other four changes are still in one patch; each needs splitting, its own `Fixes:` tag and a harness. |
| 11329d vhci root-port race | Four mixed changes. No race was reproduced; needs splitting and an ordering/TSan harness. |
| 11331b gntalloc VMA close | A credible local use-after-free (mmap walks the per-file list, close walks the global list), but it is same-domain only. Needs a rebase and a harness. |
| 11331c gntdev, s3/0004 gntdev-dmabuf | Local only. Large mixed rework; part superseded by `7620a997e485`. dma-buf reachability not shown. |
| 11331d evtchn (rest) | Unproven race hardening. The BIND_STATIC part was already mailed. |
| 11331e, s3/0003 privcmd | Qubes is not affected (PV dom0 and stubdoms). Upstream, the attacker would be a deprivileged device model on PVH/HVM. s3/0003 looks like a real XSA-487 variant by reading (same-size `mremap()`: `copy_vma()` without `->open`). Needs a PVH reproduction, then `security@xenproject.org`, not a public RFC. |
| 11331f pciback `op_work`, p2/0008 AER | DoS from a compromised stubdomain, or a real AER event is needed. The patches are large; needs a harness and review. |
| 11331g scsiback | Not used in Qubes. Four mixed changes. |
| s3/0002 netback hash mapping | Overlaps the bounce-buffer idea of the mailed netback 2/2. Wait for feedback on 2/2. |
| s3/0006 xenbus TRANSACTION_END | Root in the same domain only. WARN and leak confirmed by reading; needs a smaller fix and a harness. |

## Files

- `verdicts.json`: one record per fix (27 records).
- `kits/`: the six series and `KITS.txt`.
- `harness/`:
  - Test sources `t_*.c` with configs `cfg_*.py`.
  - The generic runner `run_harness.py`, which extracts definitions verbatim with
    `sa7.../tests/realsrc.py`.
  - The commit builders `mk_*.py` and `msgs/`.
  - `build_all.sh` and `finalize.py`.
- `logs/`: harness logs, `build-W1.log`, `prepare.log`.
- The worktree, build directory and `g-*` branches were removed after the kits were written. To rebuild,
  run `git am` on the kits onto `c7e6e95444f8`.
