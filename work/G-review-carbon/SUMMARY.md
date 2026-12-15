# Lane G-review-carbon: Hostile Review of 6 Linux Kernel RFC Patch Series

Base checked: `torvalds/linux` `c7e6e95444f8ce006354c276220cbcf1948d086a` (12 Dec 2026).
No mail was sent and no shared repository state was altered.

## Bottom Line

- **0 of 15 patches are `SEND` as-is**: none has been booted or exercised end to end in a live kernel yet (standing rule 2026-12-12), and five cross-cutting issues in the prepared kits must be fixed before mailing:
  1. **End-to-end live kernel gate:** 8 patches currently have userspace ASan/UBSan harnesses and 7 are source-only. Every kept patch now has a concrete `e2e_plan` in `verdicts.json` (two KVM VMs on AWS with `dummy_hcd` + `g_zero` for `usbip`; throwaway `e2e-*` qube pairs on bare-metal `perf2bm` for `xen-*`).
  2. **Three wrong `Fixes:` tags:**
     - `xen-blkfront 1/3` cites `3db70a853202` (Nov 2015), which never called `talk_to_blkback()` from `XenbusStateConnected`; actual culprit is `c31ecf6c126d` (`"xen/blkfront: Fix crash if backend doesn't follow the right states."`, Dec 2015).
     - `xen-netfront 2/2` cites `50ee60611bf0` (2014) and `xen-blkfront 3/3` cites `3df0e5059908` (2015). Both drivers defined `#define GRANT_INVALID_REF 0` until 28 Apr 2022, so zeroed `ring_ref` fields were already marked invalid in 2014/2015. The bugs were introduced by `145daab239a1` and `21b539711a40` (Apr 2022).
  3. **Missing `security@xenproject.org` Cc and bounded impact text:** Neither `xen-netfront` nor `xen-netback` currently includes `security@xenproject.org` in `recipients.txt`, and neither explicitly states the bounded Qubes/Xen impact (`xen-netfront 1`: leak of frontend memory back to the net backend is not shown; `xen-netback`: availability only).
  4. **Missing below-`---` disclosure on multi-patch series:** `finalize.py` only adds the `No Signed-off-by:` and AI-assistance note below `---` when `n == 1` (`xen-netback`). Individual patches `0001..000N` in the other five series omit it.
  5. **Over-broad `To:`/`Cc:` in `kits/xen/recipients.txt`:** Running `get_maintainer.pl` across `mmu_pv.c`, `gntalloc.c`, and `pci_stub.c` combined pulls five x86 architecture maintainers and `x86@kernel.org` into `To:`/`Cc:` for unrelated `drivers/xen/` patches. Split `x86/xen` (`1/3`) from `drivers/xen/gntalloc` (`2/3`).
- **Mechanical & harness verification (all passed):**
  - `scripts/checkpatch.pl --strict --no-signoff`: `0 errors, 0 warnings, 0 checks` on all 15 patches (`logs/checkpatch-*.log`).
  - `git am` onto `c7e6e95444f8`: clean for all 6 series.
  - `W=1 KCFLAGS=-Werror` kernel object builds: `rc=0, warnings=0` at base and at every commit across all 6 series (`logs/build-W1.log`).
  - Userspace ASan/UBSan harnesses rerun from scratch: all 6 configs (`usbip_stub`, `vhci_unlink`, `netfront_rx`, `netback_ctrl`, `discontig`, `gntalloc`) compile real kernel functions verbatim, fail on base, and pass patched (`logs/harness-*.log`).
- **Verdict counts across 15 patches:** **11 `SEND_CHANGED`**, **3 `DROP`**, **1 `HOLD`**.

## Per-Patch Verdicts

| Series | Patch | Tracker | Verdict | Required Changes / Reason |
|---|---|---|---|---|
| `usbip` | 1/4 `stub_rx` unlink UAF | `S3-01-K1` | `SEND_CHANGED` | Add no-S-o-b/AI note below `---`; run live 2-VM KASAN `dummy_hcd`+`g_zero` E2E test and link proof. |
| `usbip` | 2/4 `stub_rx` submit `num_urbs` UAF | `p2/0002` | `SEND_CHANGED` | Add no-S-o-b/AI note below `---`; run live 2-vCPU KASAN tweaked-control-URB E2E test and link proof. |
| `usbip` | 3/4 `stub_rx` URB array alloc-fail cleanup | `p2/0004` | `SEND_CHANGED` | Add no-S-o-b/AI note below `---`; run live KASAN + `CONFIG_FAILSLAB=y` E2E test on `stub_rx` and disclose `failslab` plainly in `Testing:`. |
| `usbip` | 4/4 `vhci_hcd` unsent unlinked URBs | `p2/0005` | `SEND_CHANGED` | Add no-S-o-b/AI note below `---`; run unassisted stalled-TCP-server `vhci_hcd` E2E test reproducing `usb_kill_urb` hung task before and clean detach after. |
| `xen-netfront` | 1/2 RX single fetch | `11329a` | `SEND_CHANGED` | Send standalone `[RFC PATCH net]`; add `security@xenproject.org` to `Cc:`; state Qubes/Xen cross-domain impact and that a leak back to the net backend is not shown; add no-S-o-b/AI note below `---`; run live 2-qube test on `perf2bm`. |
| `xen-netfront` | 2/2 queue ring ref init | `p2/0012` | `DROP` | No cross-domain attacker (local `setup_netfront` failure after 512 grant refs succeeded); wrong `Fixes:` (`50ee60611bf0` vs `145daab239a1`); must not share `security@xenproject.org` thread and not worth a standalone no-S-o-b `[RFC PATCH net]` on `netdev`. |
| `xen-netback` | 1/1 ctrl ring `req_prod` check | `s3/0001` | `SEND_CHANGED` | Add `security@xenproject.org` to `Cc:`; state Qubes/Xen impact is availability only (backend ctrl IRQ thread CPU spin); optional `READ_ONCE(req_prod)`; run live 2-qube test on `perf2bm` (2-vCPU `e2e-netback`). |
| `xen-blkfront` | 1/3 no re-setup of closed device | `p2/0009` | `SEND_CHANGED` | Fix `Fixes:` from `3db70a853202` to `c31ecf6c126d`; renumber `1/2`; add no-S-o-b/AI note below `---`; run live 2-qube `qvm-block` xenstore `5 -> 4` `BUG_ON` test on `perf2bm`. |
| `xen-blkfront` | 2/3 no re-connect in `BLKIF_STATE_ERROR` | `p2/0010` | `SEND_CHANGED` | Renumber `2/2`; add no-S-o-b/AI note below `---`; run live 2-qube `qvm-block` bogus-response + xenstore `4` `BUG_ON` test on `perf2bm`. |
| `xen-blkfront` | 3/3 ring ref init | `p2/0011` | `DROP` | No cross-domain attacker (local `setup_blkring` failure); wrong `Fixes:` (`3df0e5059908` vs `21b539711a40`); needs fault injection; dropping keeps series 100% live-reproducible untrusted-backend `BUG_ON` fixes. |
| `xen-blkback` | 1/2 ring active only after setup | `s3/0007` (1) | `SEND_CHANGED` | Send standalone 1-patch `[RFC PATCH]` (drop `Arianna Avanzini` from `Cc:`); add no-S-o-b/AI note below `---`; run live 2-qube test on `perf2bm` (throwaway storage qube for blkback, never dom0) reproducing `WARN_ON` before and clean error after. |
| `xen-blkback` | 2/2 clear stale `xenblkd` | `s3/0007` (2) | `DROP` | No cross-domain attacker; requires backend `kthread_run()` failure mid-loop + stop before schedule; needs artificial `kprobe` fault injection. |
| `xen` | 1/3 `x86/xen` `alloc_discontig_frames` free order | `p2/0013` | `SEND_CHANGED` | Split into standalone 1-patch `[RFC PATCH]` (`x86/xen`); add no-S-o-b/AI note below `---`; run live 2-vCPU Xen PV qube (`CONFIG_DEBUG_VM=y`) order-10/11 race on `perf2bm` reproducing `Bad page state` before and clean free after. |
| `xen` | 2/3 `xen/gntalloc` `add_grefs` undo underflow/leak | `s3/0005` | `SEND_CHANGED` | Split into standalone 1-patch `[RFC PATCH]` to Xen maintainers only (drop `x86@kernel.org` and x86 maintainers); add no-S-o-b/AI note below `---`; run unassisted live Xen qube test (`gnttab_max_frames=1`, `limit=2048`) reproducing permanent `-ENOSPC` wrap before and clean recovery after. |
| `xen` | 3/3 `xen-pciback` static AER waitqueue | `p2/0007` | `HOLD` | No attacker; live E2E requires nested `q35` PCIe AER (`CONFIG_PCIEAER_INJECT=m`) + `xen-pciback`/`xen-pcifront`, and `p2/0008` (AER locking in same file) is already on `HOLD` awaiting that setup. Batch with `p2/0008`. |
