# EXP-U71-ver: adversarial verification of EXP-U71 (R4.4 hypervisor second pass, FRED)

Status: done, 17 Dec 2026. Verifier: Claude Opus 5.5 for every step (93+ assistant messages, no refusals or fallbacks).
Finder: Gemini 4 Neon only (79 messages). So two model families. Every verdict below points to a file in this lane.

| Finding | Verdict | Evidence tier | Kind:priority | Where it goes | Proof folder |
|---|---|---|---|---|---|
| EXP-U71-F02: FRED PV entry/exit skip all PV speculation actions; `spec-ctrl=ibpb-entry` then leaves PV guests with no IBPB | **confirmed, narrowed** (broad claim overstated, see below) | source on staging + own disassembly + emulator (Bochs FRED, stock Xen staging and 4.22.0, Qubes config): MSR-write counts, IDT vs FRED on the same binary; no real hardware, no leak | `sec:low` | **mail** to security@xenproject.org (patchless report, no embargo), queue item `EXP-U71-ver-fred-pv-ibpb-entry`; plus tracker | `proof-for-publish/xen__x86-fred-pv-ibpb-entry/` |
| EXP-U71-F01: FRED SYSENTER returns to the PV guest kernel with IF clear | **confirmed; kind downgraded** (DoS only, Intel tech preview) | emulator (Bochs FRED), stock staging and 4.22.0 + three arms (stock fails, one-line test-only fix passes, revert fails) + debug assertion arms + interrupt measurement + regression list; source | `bug:low` | **tracker only** (non-security) | `proof-for-publish/xen__x86-fred-sysenter-if/` |
| EXP-U71-N01: Qubes patch 1016 leaves `cpufreq_xen_cnt = 1`, no cpufreq fallback | **confirmed, widened**: also hits released R4.3 on Intel without HWP; matches open user report qubes-issues#10350 | source only (patch on both branches, Xen 4.19.6 and 4.22 driver set-up); not booted | `bug:mid` | **tracker only** (non-security, user decision 14 Dec); raise with the user: an open user-reported regression has no known cause | `notes/tracker-note-cpufreq-hwp-fallback.md` |
| EXP-U71-N02: bounce frame copies 64-bit FRED `ssx` to the guest stack; `fatal_trap()` reads `%cr2` under FRED | **confirmed (bounce frame); cr2 part unverified** | source (`entry.S` 581-584, `traps.c` 1119-1120); finder's live `frame_ss` line, not re-run | `bug:low` | lane note only: the guest's own event metadata, no other domain's data | none (`notes/note-bounce-ss-and-dup.md`) |
| EXP-U71-D01: dev-qubes domid patch reintroduces the domctl_lock leak | **duplicate** of [QubesOS/qubes-vmm-xen#226](https://github.com/QubesOS/qubes-vmm-xen/pull/226) (ours, open) and N1-xen-fresh/dev-qubes-review.md | finder's source reading; #226 checked | duplicate | nothing queued | none |

Queue items written: 1 (`JUDGE-QUEUE/items/EXP-U71-ver-fred-pv-ibpb-entry.json`, copy in `queue/F02/queue-item.json`).
Non-security items: tracker notes only, no PR, issue or mail item (user decision, 14 Dec).

## F02 in short (the one item that goes out)

What holds: under FRED, `entry_FRED_R3` runs no `SPEC_CTRL_ENTRY_FROM_PV` and `restore_all_guest` jumps to the ERETU
exit before `SPEC_CTRL_EXIT_TO_PV`, VERW and the XPTI switch (staging `entry-fred.S` 13-54, `entry.S` 184; own objdump in
`logs/objdump-fred-paths.txt`). Measured in the emulator, on the same binary:

| MSR writes | IDT | FRED |
|---|---|---|
| MSR_SPEC_CTRL, 1,000 hypercalls / 200 user #UD | 2,004 / 1,606 | 0 / 0 |
| MSR_PRED_CMD with `spec-ctrl=ibpb-entry`, same windows | 1,002 / 801 | 0 / 0 |

With `spec-ctrl=ibpb-entry`, `ibpb_calculations()` also drops IBPB on context switch (boot log without `IBPB-ctxt` in
both modes), so PV guests get no IBPB at all under FRED. `spec-ctrl=ibpb-entry,ibpb` restores `IBPB-ctxt` (run
`spec-entry-staging-fred1-ibpb-entry-ibpb`).

What I refuted or downgraded in the finder's report: "Default ON on AMD Zen 6+ when any PV mitigation is active" is
misleading: by `ibpb_calculations()`, the RSB default and the Intel-only MSR_SPEC_CTRL/BHB logic, a Zen-6-class CPU
selects no PV entry action by default, so default AMD hosts lose nothing (real Zen 6 enumeration not checked). The
"IBPB-ctxt disappeared" boot line is the same with `fred=0`, by design. XPTI, RSB and VERW skips have no effect on
hardware that doesn't need them. The Intel default effects (no PV MSR_SPEC_CTRL switching, no VERW, the early-VM-exit NMI
window) are in tech preview code that upstream calls "not yet complete" (286059a3bbc7). "Xen 4.21.1+": the code is in
4.21.1 to 4.21.3 through backports, but `opt_fred = 0` there, so only with `fred=1`.

## F01 in short (tracker only)

`entry_from_pv()` clears IF in the FRED SYSENTER case (staging `traps.c` 2432); the FRED exit doesn't set it again, unlike
both IDT exits. After a user-mode SYSENTER the guest kernel ran with `rflags=0x46`; a 300M-cycle spin there saw 0 TSC
jumps (Xen got no interrupts), against 599 with the one-line fix, 0 again after reverting it, and 602 with `fred=0`. On
the debug build the next emulated instruction hit `Assertion 'regs->eflags & X86_EFLAGS_IF' failed at
arch/x86/pv/emul-priv-op.c:1371` (fix: SUCCESS; revert: assertion again). Regression list with the fix: example,
selftest, pv-iopl (both variations), xsa-339 pass under FRED and IDT. pv-iopl first ran without its variation argument
and printed `Unknown test to run` (ERROR) on stock and fixed builds alike (`logs/run-matrix.log`); rerun with the
argument passed as the module command line, it passes (`logs/run-matrix-pv-iopl.log`). Why not `sec`: denial of service only (EXP-RULES and
qubes-description-quality D4.2), FRED on Intel is tech preview and not security supported (Xen AGENTS.md 5.1 step 2), and
the assertion exists only in debug builds. AMD can't reach it (SYSENTER is #UD in 64-bit mode). By source, 64-bit Linux
PV kernels register this callback for 32-bit processes on Intel (`xen_enable_sysenter()`, Linux 6.18), so benign guests
would hit the IF-clear window too; not run.

## N01, N02, D01

N01: patch 1016 sets `{ CPUFREQ_hwp, CPUFREQ_xen }` with `cpufreq_xen_cnt = 1`, so only HWP is tried. On Xen 4.19.6
(R4.3) the Intel path loops over that count and the AMD path doesn't; on 4.22 (R4.4) both loop. The finder had R4.4 only.
qubes-issues#10350 (open, regression, affects-4.3, Ivy Bridge, `xenpm get-cpufreq-para` fails) fits, and nobody there
named a cause. One user wrote that `cpufreq=xen` didn't help, which this cause alone doesn't explain.

N02: `create_bounce_frame()` stores the whole 64-bit SS slot (`entry.S` 581-584), and for hardware exceptions
`entry_from_pv()` leaves the FRED metadata in it (only the SYSCALL, SYSENTER and INT paths rewrite `ssx`). The guest
sees its own event's type and vector there: no other domain's data, so not security. The `fatal_trap()` cr2 part depends on
whether FRED delivery still writes CR2; not checked.

D01: `qubes-vmm-xen#226` ("Fix domctl lock leak in sequential domid patch [bug:low]", ours, open, base `release4.3`)
covers the same leak; nothing queued.

## Coverage spot-check of the finder's clean claims

Checked while verifying: the only site clearing IF in a PV frame is `traps.c` 2432 (grep of every `X86_EFLAGS_IF`
write); the SYSCALL case clears only DF; nothing in `spec_ctrl.c`/`spec_ctrl_asm.h` checks FRED. Not re-checked: the
68-file diff verdicts and the dev-qubes patch-id table of `covered-clean.md`.

## Environment, cleanup

Builds and emulation on aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, KSM on; it doesn't affect these results:
the emulator's clock follows the instruction count). Xen staging bc0508cfb96d (unchanged at 17 Dec 03:40Z) and
RELEASE-4.22.0, qubes-vmm-xen main 9b0525df4bcc config, XTF 453490df6f65, Bochs 7b1baa792be0 with an MSR-write counter.
aws3 and aws4 didn't answer, so nothing ran there. No dom0, VM or lab qube was used or changed. Build trees, ISOs and
binaries were removed after the runs; kept: logs, run directories (`runs/`), sources (`src/`), first-pass results
(`logs/first-pass/`, identical to the rerun).

Files: `runs/` (35 emulator runs), `logs/` (`runs-summary.txt`, `build-all.log`, `run-matrix*.log`, `objdump-fred-paths.txt`,
arm `.meta` files, `dupcheck.md`), `src/` (tests and scripts), `queue/F02/` (FACTS, PLAN, planned mail, queue item),
`notes/`, `proof-for-publish/`, `findings-verdicts.json`.
