# EXP-U55-ver: verification of EXP-U55 (Xen MSI-X descriptor race, stale MSI-X table entry)

Both findings hold, and both are now shown live on the shipped Qubes OS 4.3.2 hypervisor by an agent other than the finder, with its own reproducers. A default `sys-usb` or `sys-net` can crash the whole host (EXP-U55-01). After `xl pci-detach -f`, the old guest can mask the interrupts of the next owner of the device (EXP-U55-02, shown with dom0 as the next owner). Both are security issues under Xen's own rules, and two judge-queue items carry bug reports (no patch) for Xen. Neither gets a Qubes OS item: 01 is DoS only under the Qubes threat model, and Qubes tools can't reach 02.

| Finding | Verdict | Evidence tier | Kind:priority | Where it should go | Proof folder |
|---|---|---|---|---|---|
| EXP-U55-01 (EXP-U39-08): `msi_free_irq()` frees MSI-X descriptors while `msixtbl_addr_to_desc()` walks them without a lock; guest-triggered host crash | confirmed, 2 of 2 independent runs from default system qubes | live: nested Qubes OS 4.3.2 lab (KVM, emulated VT-d, KSM on at L0), shipped `xen-hypervisor-4.19.6-7.fc41` (`rpm -V` clean), default Xen options plus serial console, real stub domain QEMU; source on staging `e1b61f9f54f7`, 4.19.6, 4.22.0 | Xen `sec:mid`; Qubes OS `bug:mid` (DoS only) | mail to Xen, bug report without patch (queue item `EXP-U55-ver-xen-msix-desc-free-race`, not_before 12:30 UTC); Qubes OS: tracker note only | `proof-for-publish/xenproject__xen__msix-desc-free-race/` |
| EXP-U55-02 (EXP-U39-09): `deassign_device()` leaves the old owner's MSI-X table entry and vectors; `msixtbl_find_entry()` has no owner check | confirmed with dom0 as the new owner; precondition narrowed by a negative control (needs a vector still bound at the forced detach) | live: same lab, positive run and negative control; source on staging, 4.19.6, 4.22.0 | Xen `sec:low`; Qubes OS: not reachable with Qubes tools | mail to Xen, bug report without patch (queue item `EXP-U55-ver-xen-msix-stale-entry`, not_before 12:30 UTC); Qubes OS: tracker note only | `proof-for-publish/xenproject__xen__msix-stale-entry-after-forced-detach/` |

Paths are under `/srv/qubes-lab/runs/completion-20261212/EXP-U55-ver/` on aws. Every number above comes from a file in `logs/`.

## EXP-U55-01: what I tried to refute, and what held

I looked for a guard first. The only lock the MSI-X table handlers take is `msixtbl_rcu_lock`, and it protects the list of table entries of the domain (RCU add and delete with `call_rcu`). It doesn't protect `pdev->msi_list`, where `msi_free_irq()` uses a plain `list_del()` and `xfree()` (`logs/verifier-reads.md`). No Qubes patch touches the four files involved. QEMU 9.0.2, with the Qubes stub domain patches 0006 and 0007, unbinds and unmaps vectors one at a time on disable, so the writer runs while the table entry still exists. RELEASE-4.19.6 already has the fixed refcount check in `msixtbl_pt_unregister()` (stable backport `3d932ff970`), so the entry stays live until the last vector is unbound. An earlier idea of mine, that 4.19.6 lacked that fix, was wrong and plays no part in the verdict.

Then I reproduced it in a setup closer to real use than the finder's, with a reproducer I wrote myself (`poc/u55v-msix-race.c`). The finder used its own rebuild of Xen with an upstream toolstack, a dom0 QEMU instead of the stub domain, an XTF guest and `iommu=verbose`. I used a real Qubes OS 4.3.2 dom0 with the shipped binary (banner `mockbuild ... Fri Dec  4 04:44:15 UTC 2026`), its stub domain, the qubes Qubes itself had started with their devices, and the Qubes default Xen options plus `console=vga,com1 com1=115200,8n1 noreboot`. The lab's own `loglvl=all guest_loglvl=all spec-ctrl=no sync_console` were removed first.

| Run | Attacker (root in the qube) | Result | Decisive lines |
|---|---|---|---|
| 01 | default `sys-usb` (HVM DispVM, 2 vCPUs), NEC xHCI with 16 vectors, 1 reader | host crash after 143 s, about 721 toggles | `CONTEXT: hypervisor (d1v1)`, RIP `msixtbl_addr_to_desc+0x4d` from `msixtbl_range`, `rdx: 0100100100100100`, `rbx: 00000000f20130fc` = the reader's own address, `rsi: f` |
| 04 | default `sys-net` (HVM, 2 vCPUs), 82574L with 5 vectors, 1 reader | host crash after 15 s | `CONTEXT: hypervisor (d3v1)`, same RIP and poison, `rbx: 00000000f219404c`, `rsi: 4` |

What isn't shown: any effect beyond the crash. The finder's "potential post-xfree heap UAF" stays unshown and should not appear as a claim. The times are from a nested lab with KSM on at L0 and only show that the window is easy to hit there.

## EXP-U55-02: what I tried to refute, and what held

`deassign_device()` and `pdev_msix_assign()` on staging don't touch the old owner's table entry or vectors, and `msixtbl_find_entry()` matches the guest address only. With `-f`, libxl deassigns after the unplug timeout without the device model unbinding its MSI-X pirqs. On Qubes HVM qubes it does so at once, because `libxl_device_pci_list()` finds nothing for them (EXP-U18).

Run 02 used the real `sys-usb` as the old owner and dom0 as the new one, with a helper of my own (`poc/u55v-stale.c`). After `xl pci-detach -f`, `xl debug-key Q` still listed the old owner's IRQ 39 (`d1: 55`) on the device, first under `DomIO` and then next to dom0's own vectors. `sys-usb` read dom0's mask bits through its old table address (`entry0=0x0 entry1=0x1 entry2=0x1`) and set them. dom0's live vector IRQ 40 went from `mask=1/  /0` to `mask=1/ G/1`, and dom0 didn't see a USB tablet plugged in. When `sys-usb` unmasked the vector, the interrupt count went from 41 to 79 and dom0 enumerated the tablet.

Run 03 was the negative control. `sys-usb` disabled MSI-X itself before the forced detach. No MSI stayed on the device, the old guest's reads returned its own device model's values, its write changed nothing, and dom0 saw the tablet at once. So the precondition is narrower than "a forced detach": a vector must still be bound when the device is deassigned. That holds whenever the device model never finished the unplug.

Changes against the finder's report: the new owner here was dom0, not a second HVM guest. The finder's two-guest claim rests on its own lab only. The `pci_remove_device()` use-after-free is a source-level expectation and wasn't run.

## Kind, priority and routing

Under the Qubes OS threat model, 01 is a denial of service only ("we do *not* classify mere denial-of-service (DoS) attacks as affecting the *security* of Qubes OS"; EXP-RULES says the same). Qubes tools can't reach 02. So neither gets a qubes-issues issue or PR (`tracker-notes.md`).

Both items go to Xen, and Xen's own rules decide their kind. Section 5.1 of the `AGENTS.md` in Xen staging counts as security an unprivileged guest that crashes the host "through ... MMIO ... or several vCPUs racing each other", and also "a guest attacking another guest". HVM PCI passthrough is "Supported, with caveats" in `SUPPORT.md`, and neither test device shared an interrupt or a BAR page.

The `[sec:mid]` for 01 reflects every default Qubes OS install (sys-net and sys-usb), at the price of a compromised driver domain, for a host crash. The `[sec:low]` for 02 reflects the admin-triggered forced detach.

Both items wait for `not_before` 2026-12-15T12:30:00Z. XSA-533, 534 and 536-541 are embargoed until 12:00 UTC today, and the judge should check that none of them covers these bugs before sending. The channel stays the owner's decision. The user's route is public xen-devel with Cc security@ ("ignore xen embargo", 14 Dec). Xen's `AGENTS.md` rule 1 asks AI-prepared security reports to go to security@ alone. Both queue items say so in their notes.

## Duplicates

None found. I checked `tracker/docs/submissions.md`, the judge queue (items, claimed, done, held), qubes-issues open and closed, and the published XSAs up to 551 (XSA-549 is a different IO-APIC MMIO bug). Earlier work on the same bugs, none of it sent to Xen, is superseded by these two items: tracker patch 0013 (published 5 Dec), H3-xen-boundary kit `04-msix-desc-rcu` (held), and EXP-U39 findings 08 and 09 (downgraded by EXP-U39-ver for lack of a live effect). Details: `logs/verifier-reads.md`.

## Coverage claims

Of the finder's `covered-clean.md`, only the items that bear on these two bugs were checked. Item 5 (`msixtbl_pt_cleanup()` runs at HVM domain teardown, `hvm.c:750`) holds. Items 1-4 and 6-8 were not re-audited.

## Models

Finder EXP-U55: Gemini 4 Neon, 885 of 885 assistant turns (`/srv/lanes/EXP-U55/out.jsonl`). This verification: Claude Opus 5.5, 295 of 295 turns at the time of the count, with no refusal fallback. It did the source reads, the lab work, the reproducers, the verdicts, the proof READMEs and the planned mails. Fable 5.2 was down at lane start (`family.note`), so the mails and READMEs still owe a Fable prose pass under the 14 Dec writer rule.

## Lab and cleanup

The private lab `u55v` on aws4 was an overlay of `/srv/e2e/base/base-20261212.qcow2`, 8 vCPUs and 16 GiB, booted with `intel-iommu,intremap=on,caching-mode=on` plus a spare e1000e and an nec-usb-xhci (`scripts/start-u55v.sh`). The lab's openQA stub had already attached them to `sys-net` and `sys-usb`. Its Xen options were cleaned in dom0 (`scripts/grub1.sh`). dom0 boot_ids were `b6bb8251-3301-4bcc-b48e-50e206690880` (run 01) and `1af040f5-0213-41d2-a6ea-79d261eb4a0e` (runs 02-04), and the L0 boot_id was `f5499e3c-8777-430a-b19c-e05bdad32330`.

The lab was removed at 2026-12-15T05:34:20Z. QEMU was stopped, `dom0-mux@u55v` was stopped, and `/srv/e2e/u55v` (506 MB) was deleted. The output was `NO_U55V_QEMU_LEFT`, `U55V_DIR_REMOVED` and capacity `private_labs=4/5`. No shared lab, lock or bare-metal host was used. The scratch source clones on aws2 were deleted after this summary was written.

## Files

- `SUMMARY.md`, `verdicts.json`, `STATUS` (written last).
- `planned/mail-1-msix-desc-free-race.txt` and `planned/mail-2-msix-stale-entry.txt`: the planned texts (style-check 0 failures, 0 warnings: `logs/style-check-*.txt`).
- `judge-queue-items/`: copies of the two manifests placed in `JUDGE-QUEUE/items/`.
- `proof-for-publish/`: the two proof folders (README, scrubbed logs, reproducer source, scripts).
- `tracker-notes.md`: the Qubes OS side.
- `logs/`: all run logs, the full Xen serial consoles, lab boot logs, `verifier-reads.md` (source reads, history, duplicate checks), style-check outputs.
- `scripts/`, `poc/` (with `sha256sums.txt`).
