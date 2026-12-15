# EXP-U39-ver: verification of EXP-U39 (Xen MSI, MSI-X and IOMMU teardown)

All 11 bugs are still present on current Xen staging (`8deb1ca947a0`, 14 Dec 2026), but none meets the security bar under the Qubes threat model as our rules define it. 01 and 03-05 need a compromised stub domain and end in lost interrupts or a host crash. 02 removes a Xen write protection, but no effect on other qubes was shown. 08 had no effect on stock Xen. So every finding gets a tracker note only (planned texts in `tracker-notes.md`), and no judge-queue item was added.

| Finding | Verdict | Evidence tier | Kind:priority | Goes to | Proof folder |
|---|---|---|---|---|---|
| 01 VT-d `alloc_remap_entry()` returns the end of the free block, so multi-vector MSI overwrites other devices' remapping entries | downgraded: bug confirmed, DoS only | finder: nested Xen 4.19.6-7 with emulated VT-d, stock vs patched, debug + release; verifier: source on staging + log review | bug:low | tracker only | `EXP-U39/proof-for-publish/xenproject__xen__vtd-multi-msi-irte-overwrite/` |
| 02 enabling MSI while MSI-X vectors are mapped drops the MSI-X table and PBA from `mmio_ro_ranges` | downgraded: bug confirmed, no cross-qube effect shown | same as 01 | bug:low | tracker only | `EXP-U39/proof-for-publish/xenproject__xen__msi-mode-switch-mmio-ro/` |
| 03 `MAP_PIRQ_TYPE_MULTI_MSI` with an explicit pirq skips the count check; a count of 0 crashes the host | downgraded: DoS only | same as 01 | bug:low | tracker only | `EXP-U39/proof-for-publish/xenproject__xen__multi-msi-explicit-pirq-crash/` |
| 04 `PT_IRQ_TYPE_MSI` bind on a GSI pirq dereferences a missing MSI descriptor (host crash) | downgraded: DoS only | same as 01 | bug:low | tracker only | `EXP-U39/proof-for-publish/xenproject__xen__pt-irq-msi-type-checks/` |
| 05 `msixtbl_pt_register()` on an MSI-only device dereferences a NULL `pdev->msix` (host crash) | downgraded: DoS only | same as 01 | bug:low | tracker only | `EXP-U39/proof-for-publish/xenproject__xen__pt-irq-msi-type-checks/` |
| 06 basic IOMMU quarantine zeroes host page 0 on the second deassign of an RMRR device | confirmed as bug (no attacker) | finder: live in nested VT-d; verifier: source | bug:low | tracker only | `EXP-U39/proof-for-publish/xenproject__xen__quarantine-mfn0-wipe/` |
| 07 `msix_capability_init()` leaves `host_maskall` set on early errors; later assignment fails with -EBUSY | confirmed as bug | finder: live in nested VT-d and AMD under TCG; verifier: source | bug:low | tracker only | `EXP-U39/proof-for-publish/xenproject__xen__msix-host-maskall-leak/` |
| 08 `msi_free_irq()` frees an MSI descriptor without RCU while the HVM MSI-X handlers walk the list | downgraded: race present in source, no effect on stock | source; finder's stock runs show no effect | bug:low | tracker only | `EXP-U39/proof-for-publish/xenproject__xen__h3-msix-desc-rcu-nested-vtd/` |
| 09 `deassign_device()` leaves a stale MSI-X table entry that `msixtbl_find_entry()` doesn't check against the current owner | confirmed in source, cross-domain effect not shown | source; finder's two-guest run never created the second guest | bug:low | tracker only | `EXP-U39/finding-09/` |
| 10 `pci_clean_dpci_irq()` clears the flags before returning `-ERESTART`, so dpci can be freed while the softirq is queued | confirmed in source | source only | bug:low | tracker only | `EXP-U39/finding-10/` |
| 11 the PBA end is computed in longs instead of bytes, so the read-only range can be one page short | confirmed in source | source only | bug:low | tracker only | `EXP-U39/finding-11/` |

Paths are under `/srv/qubes-lab/runs/completion-20261212/` on aws. The fix prototypes are in `EXP-U39/finding-NN/patch/`; they were written in the finder's mixed-model lane and are not submission patches.

## Why the security tags were dropped

The lane rules decide this. EXP-RULES says: "DoS-only findings are not security under the Qubes threat model unless they cross into another qube's confidentiality or integrity; treat them as non-security."

Attacker for 01-05: each needs a raw `PHYSDEVOP_map_pirq` or `XEN_DOMCTL_bind_pt_irq` call that the shipped device model never makes. libxc and QEMU never use `MAP_PIRQ_TYPE_MULTI_MSI`, which 01 and 03 need: the only user in the 4.19.6 tree is Xen's own vPCI code (`xen/arch/x86/hvm/vmsi.c:958`), which Qubes' PV dom0 doesn't use (`logs/verifier/read-wave-3.txt`). For 04, QEMU binds the device's INTx first. For 05, QEMU passes a table address only for MSI-X. The finder's lab gave a PV probe device-model rights over an HVM guest with `xc_domain_set_target`, which matches a compromised Qubes stub domain. So the attacker is an HVM qube that has already taken over its stub domain's QEMU, or dom0.

Effects:

- 03, 04 and 05 crash the host. Stock Xen hits a general protection fault (03), an assertion failure on the debug build and a page fault on the release build (04), and a page fault (05). Patched Xen returns -EDOM or -EINVAL (`logs/verifier/finder-log-lines.txt`).
- 01 writes the attacker device's source ID into another device's live remapping entry. In the stock log, slot `0027` changes from dom0's source ID `0030` to `0028`, while patched Xen keeps `0030` (`EXP-U39/finding-01/poc/c3-stock-dbg.log`, IRTE dumps before and after). VT-d checks the source ID of every remapped interrupt, so from then on the victim device's interrupts are rejected. The attacker's device can only raise its own vector through that slot. The result is lost interrupts for dom0 or another qube, not data access or interrupt injection. Only Intel VT-d is affected; the AMD code computes the start index correctly.
- 02 makes the MSI-X table page writable for a domain with I/O memory access to it. The finder's lab granted that access to the probe. On stock Xen, `rw` goes from 0 to 1; on patched Xen the call returns -EBUSY and the page stays read-only. With interrupt remapping on, MSIs that the device sends from rewritten entries still pass the same source-ID check. Without remapping, the assigned device can already send any MSI by DMA. So the lost write protection gives no reach into other qubes. I didn't check whether a guest can drive the stock device model into this sequence; the conclusion holds either way.

For 08, the race is real in source: `list_del()` and `xfree()` at `xen/arch/x86/msi.c:564-565` run while `msixtbl_addr_to_desc()` walks `pdev->msi_list` at `xen/arch/x86/hvm/vmsi.c:216` under `msixtbl_rcu_lock` only. In principle an HVM qube with an assigned MSI-X device (sys-net or sys-usb in a default install) can drive both sides, and no stub domain compromise is needed. But stock Xen survived 15,000 stub domain map/unmap cycles and 2,900 guest-driven MSI-X toggles in the finder's nested lab, and the crash-marker sections of both stock logs are empty (`EXP-U39/finding-08/poc/h3full-stock-dbg.log`, `h3full-stock-rel.log`, `h3b-stock-dbg.log`). Without a pre-fix effect the claim bar isn't met. Of the 11 findings, this is the only one that deserves more work. A run with a widened race window would show whether a crash follows, and anything beyond a crash would need evidence of memory reuse.

06 involves no attacker. Xen keeps MFN 0 out of its page allocator (`xen/common/page_alloc.c:1976`), so the zeroed page never belongs to a qube. One flaw in the finder's run: Xen rejected its `iommu=` option string (`rc=-22`), so the run used the build-default quarantine mode. That is also the shipped default, so the result stands.

For 09, the finder's report says it was not reproduced live. Its log agrees: the second guest was never created ("invalid domain identifier"), and the MSI-X state before and after the stale write is identical (`EXP-U39/finding-09/poc/c10v2-stock-dbg.log`).

## Xen's own policy

Xen's security team may treat a host crash caused by a stub domain (03-05), or the remapping-entry corruption (01), as security issues under its own policy. Our lane rules classify them as non-security, so nothing is queued. If the user wants them sent to Xen anyway, a baseline re-run by an agent other than the finder is owed first (three-arm rule). The lab scripts for that run are kept in `logs/lab/`.

## Evidence tiers

I didn't re-run any PoC live. Every finding is either DoS-only behind a compromised stub domain or not demonstrated, so no outcome of a re-run could change where it goes. The verdicts rest on two things:

- My own source read of Xen staging `8deb1ca947a0`. Every decisive line was found (`logs/verifier/staging-recheck.txt`; earlier reads are in `logs/verifier/progress.md`).
- The finder's nested-lab logs, read line by line (`logs/verifier/finder-log-lines.txt`, `read-wave-3.txt`, `read-wave-4.txt`). That lab ran nested Xen 4.19.6-7 in KVM with emulated Intel VT-d, with KSM on at L0, and the attacker position was lab-assisted with `set_target`.

## Duplicates and queue

No duplicates: `tracker/docs/submissions.md` (as of 14 Dec 17:48), the JUDGE-QUEUE dirs and the tracker's advisories, proofs and docs have no match for any of the 11 (`logs/verifier/read-wave-2.txt`). No judge-queue item was added, because no finding is a security finding and non-security submissions are stopped (user decision, 14 Dec).

## Before anyone publishes the finder's proof folders

The finder's proof READMEs and its SUMMARY label 01 and 02 "high sec" and 03-05 "sec". If those folders are published in the tracker, change the labels to match this table (bug: DoS only, or no cross-qube effect shown). Also drop the 09 "cross-domain masking" heading from the finder's log, because the run didn't show it.

## Lab and cleanup

My lab on aws4 (`/srv/qubes-lab/runs/exp-u39-ver`: Xen 4.19.6-7 debug and release builds, a baked dom0 image, XTF probes; 4.5 GB; no VM was ever started) was removed at 2026-12-14T19:59:28Z (aws4 boot_id `f5499e3c-8777-430a-b19c-e05bdad32330`). There was nothing of ours on aws3. My scratch Xen clone on aws2 was deleted after the staging re-check. The build and setup scripts are kept in `logs/lab/`.

## Models

Verification: Claude Opus 5.5 did the source re-check, the log review, the verdicts and this report, as the refusal fallback after Claude Fable 5.2 declined. Claude Fable 5.2 did the state checks and report reads before it declined. GPT 6.3 Astra ran 20 turns in the first attempt and contributed no verdict. Transcript counts are in `logs/verifier/read-wave-3.txt`. The finder lane EXP-U39 ran mostly on Gemini 4 Neon (498 turns) and Gemini 4 Carbon (112), with Claude Opus 5.5 (66) and Claude Fable 5.2 (15). So this verification comes from a different model family than most of the finding work.

## Files

- `SUMMARY.md`: this file.
- `tracker-notes.md`: one planned tracker note per finding, not posted. The style check (`--kind issue`) reports 0 failures (`logs/verifier/style-check-tracker-notes.txt`). Its one WARN is the long `Models used:` line, which the disclosure rule requires on a single line.
- `logs/verifier/`: the reads, the log extracts, the staging re-check and the lane's progress notes.
- `logs/lab/`: the aws4 lab build and setup scripts and their logs.
- `STATUS`: written last.
