# finding-01: FRED: a #PF on the return to a PV guest carries stale per-CPU event data

Status: demonstrated on an emulated FRED CPU (Bochs) with three arms and IDT controls: for one vCPU, across two vCPUs of one PV guest, and across two PV guests (domUs created by the R4.4 dom0 kernel and toolstack inside the emulation). Not run on real FRED hardware: none of our hosts has FRED. Held private and not queued: it needs an independent verifier, and the user has to decide how Xen's `AGENTS.md` fits our zero-embargo rule. A draft report for the Xen security team, with its council record, is in `mail/`. Internal lane report for the orchestrator and the verifier.

## What the code does

When Xen returns to a PV guest with FRED, a fault on the ERETU instruction that the guest caused is passed on as if it had happened in guest context. `handle_eretu_event()` (xen/arch/x86/traps.c, 4.22.0 lines 2491-2587) builds that guest frame from the fault frame. Its comment says "copy the exception information from the current frame back onto the interrupted frame", and four of its five assignments do that. The event-data copy goes the other way:

```c
*cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs);   /* 4.22.0 line 2578 */
gregs->ssx = (regs->ssx & ~0xffff) | gregs->ss;
gregs->csx = (regs->csx & ~0xffff) | gregs->cs;
gregs->error_code   = regs->error_code;
gregs->entry_vector = regs->entry_vector;
```

`cpu_regs_fred_info(f)` is the 16 bytes after frame `f` (traps.c 95-99; `struct cpu_info` in include/asm/current.h 42-44 puts `_fred` right after `guest_cpu_user_regs`). The fault frame `regs` sits lower on the stack, with the event data FRED pushed for this fault after it. `gregs` is the guest frame at the top of the stack, whose event data is the per-CPU `cpu_info->_fred`. So the fault's event data (for #PF the faulting address, which FRED doesn't write to %cr2) is overwritten, and the guest frame keeps the event data of the last ring-3 event on this CPU.

`fixup_exception_return()` then sends the fault handler's ERETS to `entry_FRED_R3`, which builds the guest frame and calls `entry_from_pv()`. That reads the event data from the guest frame's slot and calls `handle_PF(regs, fi->edata)` (line 2358) with the stale value. The IDT path reads %cr2 instead (`handle_PF_IDT()`, line 1810) and isn't affected. Only #PF uses the value on this path: #GP, #NP and #SS are recovered too, but their handlers don't read event data.

The slot is per physical CPU. The context switch copies only `struct cpu_user_regs` (`CTXT_SWITCH_STACK_BYTES`, include/asm/regs.h 26; domain.c 2111 and 2127), and nothing else in software writes `_fred` (grep of 4.22.0: the only write is line 2578, and it goes to the fault frame). FRED hardware writes it on every event from ring 3, which for PV guests means every event taken in guest kernel or guest user mode.

The line came in with 99edc6c2a0 "x86/pv: ERETU error handling" (2025-08-13). It is the same, by source, in every release tree that has FRED support:

| Tree | Reversed line | FRED default |
|---|---|---|
| 4.20.x, 4.21.0, stable-4.20 | not present | no FRED handling of this kind |
| 4.21.1, 4.21.2, 4.21.3, stable-4.21 `ae2d744193` (backport 6ad825078e) | traps.c 2574 (4.21.1), 2576 (later) | off: `opt_fred = 0`, on only with `fred=1`; docs: "work in progress and disabled by default" |
| 4.22.0, 4.22.1, stable-4.22 `0de4c39a86` | traps.c 2578 | on for AMD (286059a3bb), off for Intel unless `fred=1` |
| staging `e1b61f9f54` | traps.c 2552 | as 4.22 |

Only 4.22.0 was built and run; the other rows come from reading the trees.

## Effects

1. Functional, shown. A PV guest that returns to a code or stack segment in its LDT after Xen dropped its LDT shadow mapping (every `MMUEXT_NEW_BASEPTR`, and `MMUEXT_SET_LDT` when the base or size changes: mm.c 3328, 3364, 3848-3851) takes a #PF in ERETU. Under IDT, Xen maps the LDT page and retries, and the guest notices nothing. Under FRED, `handle_PF()` gets the stale address, can't map the LDT page, and injects a #PF with that address into the guest. Users of LDT code segments in PV guests (16-bit code under Wine or dosemu in a PV dom0 or domU) would see spurious faults.
2. Cross-context leak, shown across two vCPUs of one guest. If the guest's vCPU is descheduled between its iret hypercall and the ERETU, the event data comes from whichever PV vCPU last entered Xen from ring 3 on that CPU: its page-fault address (#PF), pending debug bits (#DB), NMI source bits or XFD_ERR (#NM). The guest reads the value as its %cr2.
3. Across domains, shown. The context switch path above is the same whether the next vCPU belongs to the same domain or another one (`__context_switch()` only adds a dirty-cpumask update for a domain change). In the two-guest run below, one PV guest received the page-fault address of another PV guest as its own %cr2. In Qubes the possible sources are dom0, the other stub domains and any PV qube. HVM and PVH guests leave VMX or SVM through VM exits, which don't write `_fred`, so their data can't appear.

None of this lets the guest act on Xen or on another domain's memory. `fixup_page_fault()` with a guest-chosen address only touches the guest's own LDT and GDT area (`handle_gdt_ldt_mapping_fault()`, traps.c 1522, checks `vcpu_area != curr->vcpu_id`) and its own page tables. What leaks is event data: fault addresses (virtual addresses, so layout information), debug and NMI bits. No memory contents.

## Who could reach it

| Condition | Value |
|---|---|
| Xen | 4.22.0 and later by default on AMD; 4.21.1 and later 4.21 releases only with `fred=1`; R4.4 builds 4.22.0 |
| Hardware | CPUs with FRED: AMD Zen 6 (FRED on by default, "fully supported on AMD hardware"), Intel Panther Lake and Diamond Rapids (off unless `fred=1`, "tech preview, and in particular not security supported"), per docs/misc/xen-command-line.pandoc 1259-1268 in 4.22.0 |
| Attacker | a PV domain's kernel: in Qubes a compromised stub domain (after a device-model compromise from its HVM qube), or a PV qube (opt-in); dom0 is PV too but is trusted |
| Victims | other PV domains with vCPUs on the same physical CPUs: dom0, other stub domains, PV qubes |

## Evidence

| Tier | Result |
|---|---|
| Source reading (4.22.0, stable-4.22, staging) | as above |
| XTF `pv-ldt-return` on IDT hosts (nested labs under KVM, KSM on at L0) | SUCCESS on `xen-hypervisor-4.19.6-7` (dom0 boot_id `bc0c5942-3438-4f30-a797-90a308f0e0b7`) and on `xen-hypervisor-4.22.0-1.18`, the R4.4 development build (private overlay of the R4.4 base image on aws4, dom0 boot_id `4db99a0d-f687-440f-bfb2-7e1ef7bfe266`, "Using IDT event delivery") |
| Emulated FRED CPU: Bochs `1a795b1c94c3` (2026-12-14), `wildcat_lake` model, 1 CPU; Xen 4.22.0 built with the Qubes config, `fred=1`; host aws3 boot_id `b09c74d7-8e85-44e6-8f77-eae7f8c6831a` | see the three tables below |
| Real FRED hardware | not run: aws3, aws4 and e2e1 (Xeon 6975P-C), aws2 (EPYC Genoa), perf2bm and perf3bm (Xeon E-2386G) have no FRED |
| Two PV domains | run in Bochs: a PV dom0 with the R4.4 dom0 kernel `6.18.66-2.qubes.33.fc41` and the Xen 4.22 toolstack (`xl`, `xenstored`, `xenconsoled`) from the R4.4 base image starts two PV domUs pinned to the one CPU; see the third table below |

`pv-ldt-return` (one vCPU; phase 1 keeps the LDT page writable, so Xen must reflect a #PF whose %cr2 is the LDT address; phase 2 makes it read-only, so the return must succeed):

| Xen arm | Event delivery | Phase 1 %cr2 (LDT at 0x110000) | Phase 2 | Result |
|---|---|---|---|---|
| stock 4.22.0 | FRED | 0 | #PF, %cr2 0 | FAILURE |
| copy reversed (test-only change) | FRED | 0x110000 | no fault | SUCCESS |
| fix reverted | FRED | 0 | #PF, %cr2 0 | FAILURE |
| stock 4.22.0 | IDT (`fred=0`) | 0x110000 | no fault | SUCCESS |
| copy reversed | IDT | 0x110000 | no fault | SUCCESS |

The stale value is 0 here because the last ring-3 event before the ERETU is the guest's own SYSCALL for the iret hypercall, whose event data is 0.

Bochs calls its FRED emulation experimental. The conclusion doesn't rest on emulator corner cases: the emulated CPU, the guest and the command line are the same in every FRED arm, and swapping Xen's one line is what flips the result.

`pv-ldt-return-2vcpu` (two vCPUs of one guest on one CPU; vCPU1 spins on a #PF at the marker 0x5ec7e7000000 and never makes a hypercall; vCPU0 returns 20,000 times to its read-only LDT code segment, dropping the shadow mapping before each return):

| Xen arm | Event delivery | Faults on vCPU0 | %cr2 0 | %cr2 = vCPU1's marker | Result |
|---|---|---|---|---|---|
| stock 4.22.0 | FRED | 20,000 | 19,625 | 375 | FAILURE |
| copy reversed | FRED | 0 | 0 | 0 | SUCCESS |
| fix reverted | FRED | 20,000 | 19,625 | 375 | FAILURE |
| stock 4.22.0 | IDT | 0 | 0 | 0 | SUCCESS |

`pv-ldt-return-xdom` with `pv-pf-spin` (two PV domUs, 1 vCPU and 32 MiB each, both `cpus = "0"`, created with `xl create` from the initramfs in `poc/xdom/`; domU `spin` spins on a #PF at the marker 0x1dead0000000; domU `recv` returns 50,000 times to its read-only LDT code segment, dropping the shadow mapping before each return; dom0 has 1 vCPU and 320 MiB):

| Xen binary | Event delivery | Faults in `recv` | %cr2 0 | %cr2 = `spin`'s marker | Result |
|---|---|---|---|---|---|
| stock 4.22.0 | FRED | 50,000 | 49,728 | 272 | FAILURE |
| copy reversed | FRED | 0 | 0 | 0 | SUCCESS |
| fix reverted | FRED | 50,000 | 49,570 | 430 | FAILURE |
| stock 4.22.0 | IDT | 0 | 0 | 0 | SUCCESS |
| R4.4 `xen-hypervisor-4.22.0-1.18` | FRED | 50,000 | 49,921 | 79 | FAILURE |

The counts differ between the FRED failures because this run depends on timing (the dom0 kernel, `xl` and the scheduler), and the images boot with different timing. Stock and swapped back are the same code: they differ only in the build time stamp and the build ID (26 of 2,617,412 bytes uncompressed). They compress differently, so GRUB unpacks them in a different time and Xen starts at a different TSC (first console time stamp 0x40c68dd7 against 0x40c370f5). The single-domain tests don't depend on that and repeat exactly. The result is the same in each FRED failure: the guest got another domain's fault address. Serial logs, Bochs configuration, GRUB entry and run metadata: `poc/bochs/runs/xdom-<arm>-fred<0|1>/`; scripts `poc/bochs/scripts/bochs-xdom-run.sh`, `bochs-batch-xdom.sh`, `xdom-init` and `mk-xdom-initramfs.sh`; test sources and the images used: `poc/xdom/tests/`; input hashes `poc/xdom/inputs.sha256` and `poc/BUILD.txt`.

The shipped R4.4 development hypervisor behaves the same. `xen-4.22.0.gz` from `xen-hypervisor-4.22.0-1.18` (copied read-only from the `/boot` partition of `base-r44dev-20261214.qcow2`, sha256 `2f9b02b8ef9a…`; its `.config` differs from the arms' only in the compiler lines) fails `pv-ldt-return` with FRED (both phases, `%cr2` 0) and fails `pv-ldt-return-2vcpu` with 20,000 faults, 1 of them with vCPU1's marker. With `fred=0` both pass.

Regression checks with FRED on: `test-pv64-example` and `test-pv64-selftest` pass on stock and with the copy reversed. The 39 XTF PV64 tests built here, run as dom0 on stock 4.22.0 with `fred=1` and `fred=0`, give the same result in both modes; with their set-up fixed (`pv-iopl` with each variation, `xsa-296` with two vCPUs) they pass in both modes. In the single-domain runs Bochs is deterministic, so the reverted arm repeats the stock numbers exactly. Raw serial logs, the run metadata and the scripts are in `poc/bochs/`; the XTF sources in `poc/`, `poc/pv-ldt-return-2vcpu/` and `poc/xdom/tests/`; build hashes in `poc/BUILD.txt`.

## Fix, in words

Copy the event data from the fault frame to the guest frame, like the four assignments after it: the destination is `cpu_regs_fred_info(gregs)` and the source `cpu_regs_fred_info(regs)`. `patch/PATCH-SPEC.md` has the details for a writer. The test-only change used for the arms is `arms/fixed-test-only.diff`; it is not for submission (Xen asks for bug reports without patches).

## Duplicate check

No item in the tracker, the judge queue, `docs/submissions.md` or the GitHub snapshot mentions FRED, ERETU or this function (checked 15 Dec 05:00Z). No commit on `staging` (to e1b61f9f54) or `stable-4.22` (to 0de4c39a86) after 4.22.0 changes the line. The xen-devel thread indexes for November and December 2026 have no subject with ERETU, `eretu` or `fred_info`; the only FRED thread is "x86/shutdown: Move out of FRED mode for triple-fault reboot" (checked 15 Dec 05:45Z). lore.kernel.org couldn't be searched (bot wall). Re-checked 15 Dec 09:00Z: `staging` is still at e1b61f9f54 and `stable-4.22` at 0de4c39a86, both with the line; the XSA list still ends at XSA-551; the only new December xen-devel subject with FRED ("x86/traps: refresh the BSP's rsp0 under FRED when its stack moves") is about another path.

## Recommendation for the orchestrator

Xen's own `AGENTS.md` (root of `staging`, last changed 5a6de28c70da on 9 Dec; saved as `notes/xen-AGENTS.md`) governs this. It tells AI assistants that a possible security issue goes to security@xenproject.org "first, and nowhere else", stays private until the security team says otherwise, and must not be passed to other models or online services. By its section 5.1 this qualifies: an unprivileged PV guest kernel triggers it, FRED is supported on AMD, and disclosure of other-domain data can't be ruled out. That conflicts with our zero-embargo publication rule, so the user has to decide. Until then:

- the proof folder is in `proof-held/`, not `proof-for-publish/`, so no judge publishes it;
- nothing is queued;
- council round 2 isn't run, because it would send the details to more model services (round 1 already sent the plan to three, before I read Xen's file; the draft says so).

Recommended: send `mail/report.txt` (To and Subject in `mail/recipients.txt`) to security@xenproject.org as a private report after an independent verifier has rerun the Bochs arms and checked the reading, and hold the proof until the security team agrees to publication. The team has FRED hardware: the Xen CI has a Panther Lake runner with FRED on (d9e36605ff1d). Our claim bar allows the report because "the team will be able to take reasonable steps to verify" it with the reproducer. The council record is in `/srv/lanes/council/EXP-U56-F01-xen-report/` (copied to the lab host's `COUNCIL/`).

For our own tag: the two-domain run now shows the boundary break across domains, on an emulated FRED CPU with the shipped R4.4 hypervisor binary, the R4.4 dom0 kernel and the Xen 4.22 toolstack. The four grounds: the attacker is the kernel of a PV domain (in Qubes a compromised stub domain or a PV qube); the boundary is domain to domain through Xen (another domain's page-fault addresses, which are layout information, never memory contents); the precondition is a FRED CPU with FRED on (the 4.22 default on AMD, `fred=1` on Intel) and vCPUs of both domains sharing a physical CPU; what was shown is 79 to 430 of 50,000 returns carrying the other domain's fault address, 0 with the line swapped and 0 under IDT. By "kind follows demonstrated impact" that points to `sec`, with the evidence tier named (emulated CPU, not FRED hardware). The priority judge should re-judge; suggested `[sec:low]` (layout information only, needs a compromised PV domain and a FRED CPU; R4.4 isn't released).

`mail/report.txt` and the held proof README carry the two-guest results (updated by Claude Opus 5.5 after the runs).

Xen's `AGENTS.md` and model services: Claude Opus 5.5 declined the turn that followed the two-domain runs, and the refusal fallback `ai-gateway/gemini/gemini-4-neon` answered it (07:24:55-07:29:20Z, 13 messages). That turn rechecked the two-domain logs and test sources and archived the raw runs. It read the finding's details, so they also reached that service. At the same time a forked memory-reflection session on Claude Opus 5.5 recorded the two-domain results in this report, `findings.json` and the summary draft (07:25-07:31Z, 23 messages); it wrongly credited that recording to Gemini, corrected here. The report to the security team says so, next to the council round 1 note.

Models used: source review, XTF probes, Bochs setup and runs (including the two-domain runs), test-only change and this report by Claude Opus 5.5 (`anthropic/claude-opus-5-5`, the lane session and one forked session); a recheck of the two-domain logs and test sources, the archive of the raw runs and a lane note by Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, refusal fallback). Not yet checked by an independent verifier.
