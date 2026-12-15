# EXP-U39-XEN-FABLE lane notes

skills loaded: qubes-submission-council, qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-14T21:05:29Z
guide read: xen 2026-12-14T21:05:29Z

skills loaded: qubes-submission-council, qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-15T10:10:22Z (new session, Claude Opus 5.5 as refusal fallback for Claude Fable 5.1)
guide read: xen 2026-12-15T10:10:22Z

skills loaded: qubes-submission-council, qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-15T11:05:13Z (session 6, Claude Opus 5.5 as writer while Fable 5.2 is constrained)
guide read: xen 2026-12-15T11:05:13Z

## Progress (session 6)

- Lab: private nested Qubes OS 4.3.2 `u39xf` on aws3 (KVM, emulated VT-d with interrupt remapping, KSM on at L0), Qubes default Xen options plus `console=vga,com1 com1=115200,8n1 noreboot`. A spare e1000e and an xHCI are attached to sys-net and sys-usb, plus an MSI-only ich9-ahci (dom0 00:12.0, guest slot 00:08.0) attached to sys-net for 03, 04 and 05.
- Stub-domain probe `work/poc/u39xf-dmprobe.c` (static) was added to both Qubes stub-domain rootfs images with a xenstore command loop (`work/lab/dm-install.sh`). The originals are kept in dom0 `/root/u39xf/orig-*` and must be restored before the lab is removed.
- Arm 1, shipped xen-hypervisor-4.19.6-7 (rpm -V clean):
  - 09 reproduced: dom0's IRQ 43 went to `mask=1/ G/1` after sys-usb's stale write; the tablet was not seen while masked and was seen after the unmask (41 -> 79 interrupts).
  - 08 reproduced: host crash after 675 s, `msixtbl_addr_to_desc+0x4d` from `msixtbl_range`, rdx LIST_POISON1, `CONTEXT: hypervisor (d1v1)`.
  - 01 reproduced (boot A2): the two-vector MSI from sys-usb's stub domain got entries 0x2e and 0x2f; dom0's AHCI entry 0x2f changed from SID 00fa vector 62 to SID 0088 vector 5b.
- Classification change after council round 1: 01, 03, 04 and 05 become "security, disputed" (SUPPORT.md precedence and XSA-238/XSA-276 against AGENTS.md 5.1, which Roger Pau Monne wrote on 4 Dec), the same as XEN-KITS-PUBLIC's ioreq kit. 02 re-opened: the source shows `__pci_enable_msi()` drops one MSI-X count for an entry that stays mapped, so `used_entries` can reach 0 and `msix_capability_init()` then crashes the next owner. Being tested live.
- Builds (aws2 `work/builds`): fix08, fix09 (reworked: release pirqs at deassign), reverted (stock source, my compiler), fixall (all seven test changes, sha256 5cc46915c939...).
- Lesson: never pass note text through a shell string (backticks became command substitutions once; nothing ran).

skills loaded: qubes-submission-council, qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-15T14:55:25Z (session 10, Claude Opus 5.5 as writer while Fable 5.2 is constrained)
guide read: xen 2026-12-15T14:55:25Z

## Progress (session 10)

- On resume (14:38 UTC): lab u39xf on aws3 still up; the test sequence `rest` (seq.sh with steps-rest.txt) was at step 13 of 33. Its monitor had died with session 9; a new standing monitor watches seq-rest.log.
- 02, new evidence (shipped arm, 14:24 run): sys-usb's kernel sets the MSI enable bit through the stock device model while one MSI-X entry is bound. Xen prints "MSI-X already in use", and after sys-usb shuts down every MSI-X mapping of the next owner fails with err 61 (ENODATA, msix_capability_init() with used_entries != 0 and table.first == 0). Control run (no toggle) works; fix-all build: both control and attack work. Classification: security under Xen's step 1 (unprivileged guest through an emulated device), sec:low.
- 04: the bind still returns EBUSY on the shipped build, because dom0 (pciback's handler) keeps GSI 21 bound. The guest's COMMAND=0 write does not reach the device (QEMU emulates the decode bits). The reverted and shipped 04u steps left in the sequence will likely show the same.
- sys-usb could not be started again after the 02 attack: xc_assign_device EBUSY (pci_reset_msix_state() sees MASKALL on a device with no reset method). Lab-specific, not claimed.

- 15:35-15:52 UTC: 02 re-run on the shipped build after restoring the original stub domain images (rpm -V clean): control works, attack breaks the next guest. dom0 as next owner works (pciback logs "MSI-X release failed (-16)"); after dom0 hands the device back to pciback, sys-usb has working MSI-X again. This corrected the 02 mechanism: used_entries reaches 0 (pciback's PHYSDEVOP_prepare_msix reference lost), it doesn't wrap.
- A duplicate start of the stock-stub-domain runs happened (shell grouping slip plus a d0 call reading the script's stdin). Both copies were stopped, the state was reset and one locked copy (flock stockdm.lock) ran; the aborted logs are kept as aborted-*.log and are not used.
- 16:20 onward: single-change builds run in one locked sequence: fix02 control and attack (next guest works), fix09 (stale write doesn't reach dom0), reverted with stock stub domains (02 attack breaks the next guest), fix08 1,200 s (running), then back to shipped.
- Council: plan rounds 1-3 (round 1 complete; rounds 2 and 3 incomplete, Gemini timeouts). Mail round 1: 08 complete and blocking, 02 and 09 incomplete. Round 2 for 02 and 09 started 16:55; 08 waits for the fix08 run.

skills loaded: qubes-submission-council, qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-15T21:12:50Z (session 12, Claude Opus 5.5 as writer while Fable 5.2 is constrained)
guide read: xen 2026-12-15T21:12:50Z

## Progress (session 12, 21:08 UTC onward)

- On resume: aws3 and aws4 don't answer on SSH or ping from aws2, the lab host or e2e1 (from 21:08 UTC), so lab u39xf on aws3 can't be reached or removed. Its last logged state (17:07 UTC): the locked sequence had staged the shipped hypervisor and was rebooting; the stub domain images were restored at 15:35 (rpm -V clean). The 08 single-change run had finished: no crash in 1,200 s, toggles=18937, host and qube answered, driver rebound.
- Duplicate search repeated at 21:15 UTC (CLASSIFY.md): no match. New: XSA-552 (unrelated), msg01164 (our answer to Stefano), staging/master at 63ff34b475b8 with no change to the cited files. Jan's November locking series fixes none of the three.
- Fixes found while checking claims: the -ENODATA path came with beb54596cfda (2020, XSA-337), not 4245d331e0e7; for 02 the logic, not the code, is the same across branches; upstream libxl also skips the unplug request on a forced detach from a guest with a stub domain (09 step 2 corrected). The 08 crash times are when the harness saw the crash.
- Subjects now end with the [kind:priority] tag (checker FAIL otherwise; PLAN.md last section).
- Proof READMEs got a Code history section; work/check-qubes-patches.sh checks the 80 Qubes patches against the cited files (none touches them).
- Council: mail-08 round 2 (3 valid, blocking, answered), mail-02 round 3 (2 valid, blocking, answered), mail-09 round 3 (3 valid, blocking on the route plus one fixed point, answered). Rounds 08 r3, 02 r4, 09 r4 started 21:55 UTC with council-context-mail-r4.md.
