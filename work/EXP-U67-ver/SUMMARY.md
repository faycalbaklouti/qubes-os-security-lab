# EXP-U67-ver: adversarial verification of EXP-U67 (Xen grant tables and guest areas, 4.19.6-9 and 4.22)

| Finding | Verdict | Evidence tier | Proposed kind:priority | Where it goes | Proof / note |
|---|---|---|---|---|---|
| EXP-U67-01: x86 `GNTTABOP_cache_flush` at a page offset flushes into the next page; a PV guest crashes Xen | **confirmed** (security for Xen; DoS only for Qubes OS) | live, nested KVM (KSM off): shipped `xen-hypervisor-4.19.6-9.fc41` release binary, unprivileged PV guest, 3 of 3 host crashes (H5, H7, H8, two of them blind); same source unmodified crashes (R1); same source with 5642a6055c backported returns `-ENOSYS` (D2); offset-0 control keeps running (H6); debug build crashes on any page (C). Not run on bare metal | Xen `[sec:mid]`; Qubes OS `bug:low` (DoS only) | mail to security@xenproject.org alone, no patch: queue item `EXP-U67-ver-xen-gnttab-cache-flush-overrun` (council still to run). Qubes OS: no item | `proof-for-publish/xenproject__xen__gnttab-cache-flush-page-overrun/` |
| EXP-U67-02: `domain_kill()` releases foreign grant references before `pci_release_devices()` | **downgraded** to hardening: the order is real, but no attacker-controlled path keeps a device assigned at destroy | source reading and git history (no live run: the verdict is about the absence of an attacker path) | `bug:low` | tracker note only | `tracker-notes/EXP-U67-02-teardown-order.md` |
| EXP-U67-N01: qubes-vmm-xen `main` (4.22.0-1) lacks XSA-552 | **confirmed**, informational: R4.4 isn't released | source comparison, Qubes repository check (`r4.4` returns 404) | info (`bug:low` at most) | tracker note only | `tracker-notes/EXP-U67-N01-r44-xsa552.md` |
| EXP-U67-D01: `11327-02` is XSA-552 | **confirmed duplicate** of XSA-552 / QSB-131 | Qubes patches `0513`/`0514` byte-identical to xenbits `xsa552/xsa552-4.19-{1,2}.patch` (sha256 match) | n/a | nothing: held item `XKe2e2-xen-02-vcpu-time-remote-update` stays held | `logs/07-xsa552-dups-n01.log` |
| EXP-U67-D02: XSA-520 fix absent from 4.19.6-9 | **confirmed duplicate** of XSA-520 (Qubes OS rates it "No", DoS only) | source extract of the R4.3 tree vs `stable-4.19` | n/a | nothing | `logs/02-apply-and-cacheflush-code.log` |
| EXP-U67-D03: debug-only `ASSERT_UNREACHABLE()` in `get_paged_frame()` | **duplicate** of tracker `11327-09` (not re-run) | tracker lookup | n/a | nothing | `logs/07-xsa552-dups-n01.log` |
| EXP-U67-D04: PV `GNTTABOP_transfer` M2P race | **duplicate** of tracker Advisory 22 (not re-run) | tracker lookup | n/a | nothing | `logs/07-xsa552-dups-n01.log` |
| Handoff note for EXP-U68 (PV unmap drops references after a failed IOMMU unmap) | already covered: EXP-U68-H1, confirmed as hardening by EXP-U68-ver | lookup | n/a | nothing here | EXP-U68-ver `SUMMARY.md` |

## EXP-U67-01 in one paragraph

An unprivileged x86 PV guest asks `GNTTABOP_cache_flush` to clean one byte at offset 4095 of its own page. `_cache_flush()` adds the offset, and the x86 helpers flush a whole page from there (`flush_area_local(p, FLUSH_CACHE | FLUSH_ORDER(0))` and then `cache_flush(va, 4096)`). `CLFLUSH` on the next page faults when that page isn't mapped. On release builds that happens after the last page of a RAM region when the next range is neither RAM nor an EFI runtime region. The guest got such a page (`0x80a`, followed by ACPI NVS) by asking `XENMEM_increase_reservation` for pages below 16 MiB, and Xen crashed with `FATAL PAGE FAULT` at `ffff83000080b000`, `CONTEXT: hypervisor (d1v0)`. Affected: x86 Xen 4.18, 4.19 and 4.20 (same code on all three branches; only 4.19 was booted). Fixed in 4.21 and later by 5642a6055c, which makes the operation Arm-only. HVM and PVH guests can't reach it.

## Runs (all on the KVM host `aws`, boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM off, QEMU 8.2.2 q35, 4 vCPUs, 3 GiB)

| Run | Hypervisor | Firmware, dom0 | Guest | Result | Log |
|---|---|---|---|---|---|
| B2 | shipped | SeaBIOS, Qubes 6.18 dom0 | all own pages at offset 0 | SUCCESS, Xen running | `runs/B2-*` |
| A2 | shipped | SeaBIOS | all 630,016 own pages at offset 4095 | SUCCESS: guest owned no page before an unmapped range | `runs/A2-*` |
| C | self-built debug | SeaBIOS | offset 4095 | FATAL PAGE FAULT in the map cache (`ffff82004000e000`) | `runs/C-*` |
| D | self-built + backport | SeaBIOS | offset 4095 | `rc=-38`, SKIP | `runs/D-*` |
| E | shipped | OVMF, S3 on, Qubes dom0 | n/a | dom0 doesn't boot: its 2-64 MiB load range collides with OVMF ACPI NVS at 8 MiB (lab artifact) | `runs/E-*` |
| E2, E3, G2 | shipped | OVMF, S3 off | offset 4095, probes | SUCCESS; the region ends there border EFI runtime data | `runs/E2-*`, `runs/E3-*`, `runs/G2-*` |
| G1, S1 | shipped | SeaBIOS | probes, then 256 pages below 2 GiB | SUCCESS; last page below the firmware range never owned by any domain (`-EPERM`), probably held by Xen | `runs/G1-*`, `runs/S1-*` |
| H1, H2 | shipped | OVMF, S3 on, Ubuntu 7.0 dom0 | all memory but 64 MB | SUCCESS; no region-end page owned | `runs/H1-*`, `runs/H2-*` |
| H3, H4 | shipped | same | all memory but 4 MB | guest owns `0x7ed3e` and `0x7f8ec` (end before EFI runtime data): flush at 4095 returns 0, no crash | `runs/H3-*`, `runs/H4-*` |
| **H5** | **shipped** | same | probe, then 256 pages below 16 MiB | **got `0x80a`, flush at 4095: FATAL PAGE FAULT `ffff83000080b000`, host reset** | `runs/H5-*` |
| H6 | shipped | same | same, offset 0 | got `0x80a` and `0x80f`, rc=0, SUCCESS | `runs/H6-*` |
| **H7, H8** | **shipped** | same | blind test (no host knowledge); H8 built from the published sources | **same crash** | `runs/H7-*`, `runs/H8-*` |
| R1 | self-built release, unmodified | same | blind | same crash | `runs/R1-*` |
| D2 | self-built + backport of 5642a6055c | same | blind | `rc=-38`, SKIP, Xen running | `runs/D2-*` |

Runs A and B (first attempt) only show that the operation is reachable: the harness hit the 1 MiB allocation headroom of libxl after 256 pages. Run F, the control for E, was stopped after the same boot failure. F2 and F3 are the offset-0 controls of the S3-off layout.

## Finder claims checked

- Confirmed: the overrun path at `grant_table.c:3639-3647`, `flushtlb.h:188-199` and `flushtlb.c:238-302` on 4.19.6-9; HVM and PVH can't reach it (`hvm_grant_table_op()` allows eight other operations); `stable-4.22` and `staging` don't build it on x86; Qubes patches `0513`/`0514` equal the xenbits XSA-552 patches byte for byte; grant v2 is off by default in the R4.3 tree (`GNTTAB_MAX_VERSION 1`).
- Corrected: a non-2MiB-aligned RAM end isn't the condition. Any RAM region end whose next range is unmapped works, and a region end before an EFI runtime region doesn't (Xen maps those regions into the direct map). The finder also never got a page that sits before an unmapped range and didn't run a crash; this lane did.
- Corrected for EXP-U67-02: XSA-380 (b1ee10be5625) didn't create the teardown order. It exists in 4.14 and dates from d884b10778 (2006).
- Confirmed for EXP-U67-02: `pci_remove_detached()` ignores a failed `xc_deassign_device()` (`libxl_pci.c:2352` sets `rc = 0`), but no guest can make deassign fail in a default install.

## Duplicate checks

Rechecked right before queueing (`logs/15-duplicate-gate-before-queue.log`): tracker `docs/submissions.md`, every JUDGE-QUEUE directory, other lanes' files since this lane started, GitHub search, the xen-devel thread indexes from 2025-03 to 2026-12 (`logs/09-*`, `logs/10-*`; the May 2025 review of 5642a6055c and the November 2026 XSA-519/520 follow-up never mention the overrun), and the XSA list up to XSA-552 (`xsa-list-20261217.txt`). No duplicate.

## Models

| Step | Model |
|---|---|
| Finding (lane EXP-U67) | Gemini 4 Neon and Gemini 4 Carbon |
| Everything in this lane: code reading, PoC, builds, lab runs, verdicts, proof README, planned mail, tracker notes, queue item | Claude Opus 5.5 (`anthropic/claude-opus-5-5`): 115 of 115 assistant messages at 04:51 UTC, no refusal fallback |
| Review of the planned mail | not done yet: the judge runs the council with a critic of another family |

## Style checks

- Proof README (`--kind issue`): 0 failures, 1 warning. The `models-line` warning doesn't apply, because the file is the proof page, where the per-step model list belongs.
- Planned mail (`--kind mail --repo xen-project/xen`): 0 failures, 1 warning. S11 is on verbatim `(XEN)` console lines, which can't be reworded.

## Lab and cleanup

All runs used throwaway QEMU VMs on `aws`. Every VM exited by itself or was stopped by PID, and none is left. No bare-metal host was changed: perf2bm and perf3bm were only read (`xl info`, `xl dmesg`, `/sys/firmware/efi`). aws3, aws4 and e2e1 didn't answer. Source trees and copied binaries were deleted after the runs; logs, run info, PoC sources, the shipped `xen.gz` with its symbols and the self-built `xen.gz` files stay in this directory.

## Files

`logs/` (numbered command outputs), `runs/<run>/` (serial logs and run info), `poc/` (test sources and binaries), `lab/` (dom0 init, run scripts, initramfs images), `builds/` (self-built `xen.gz` and the backport diff), `shipped/` (the shipped `xen.gz` and symbols), `planned/` (mail, its style check and a copy of the queue item), `proof-for-publish/` (the folder to publish), `tracker-notes/`, `stylecheck/`, `NOTES.md`.
