# FACTS-V-020-01: ns2ticks() 64-bit overflow wraps far-future deadlines to 0 in reprogram_hpet_evt_channel(), hanging Xen 4.22 hosts using HPET broadcast

Approved by XEN-WAVE-TRIAGE-B5-NEON (`ai-gateway/gemini/gemini-4-neon`), 22 Dec 2026. Writers use only the facts on this sheet. Each fact was checked against the source trees and the lab verdict lines named below. The names under "Internal notes" never go into a mail or an issue.

Routes:

1. A patchless bug report to `security@xenproject.org`, with the fix described in words and no patch or exploit code. Under Xen `AGENTS.md` section 5.1, any unprivileged guest (HVM, PVH, or PV) can permanently hang a released Xen `4.22.0`/`4.22.1` host running HPET broadcast (`!X86_FEATURE_XEN_ARAT` or `arat=0 hpetbroadcast`) with interrupts disabled and `ch->lock` held. Remind the team in the opening lines that this report is public from the start and that no embargo applies.
2. No `QubesOS/qubes-issues` ticket: under the Qubes OS threat model this is a DoS-only host hang (`bug:low`), does not affect Qubes R4.3 (Xen `4.19.6` retains `MAX_DELTA_NS = 10s`), and on R4.4 (Xen `4.22`) requires pre-ARAT x86 hardware or explicit `arat=0 hpetbroadcast`.

## Summary

Upstream commit `5eedd1fa1d` (22 Jan 2026, first released in Xen `4.22.0`) removed the 10-second `MAX_DELTA_NS` cap in `reprogram_hpet_evt_channel()` and added `if ( delta > UINT32_MAX )` after `ns2ticks(delta, ch->shift, ch->mult)`. Because every HPET channel uses `shift = 32`, `ns2ticks()` computes `((uint64_t)nsec * factor) >> 32`, which overflows 64 bits before the shifted result can ever exceed `UINT32_MAX`, making the `delta > UINT32_MAX` check dead code and wrapping far-future deadlines modulo `2^32` ticks. When a wrapped deadline yields `delta == 0` on the `force == 1` path (`hpet_broadcast_enter()`), `hpet_next_event(0, ch->idx)` always returns `-ETIME` and `delta += delta` keeps `delta == 0` forever, wedging the CPU with interrupts disabled and `ch->lock` held and deadlocking other CPUs that acquire `ch->lock`.

## The code

| What | r44 (`Xen 4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`) | r43 (`Xen 4.19.6` + `release4.3` `60777e871b5a`, rel 9) | `staging` (`779c0514aa`) | `stable-4.22` (`59e7e39179`) | `stable-4.19` (`f671f965a5`) |
|---|---|---|---|---|---|
| `ns2ticks()` doing `((uint64_t)nsec * factor) >> shift` (`xen/arch/x86/hpet.c`) | 118-124 | 117-123 (capped by `MAX_DELTA_NS`) | 118-124 | 118-124 | 117-123 (not affected) |
| `hpet_next_event()` returning `-ETIME` unconditionally when `delta == 0` (`xen/arch/x86/hpet.c`) | 126-140 (line 139) | 125-139 | 126-140 | 126-140 | 125-139 |
| `reprogram_hpet_evt_channel()` dead `delta > UINT32_MAX` check and `delta += delta` loop (`xen/arch/x86/hpet.c`) | 142-181 (lines 166-178) | **not affected** (retains `MAX_DELTA_NS = 10s` at line 170) | 142-181 (lines 166-178) | 142-181 (lines 166-178) | **not affected** |
| Channel setup fixing `shift = 32` (`xen/arch/x86/hpet.c`) | 634-636 | 640-642 | 634-636 | 634-636 | 640-642 |
| `hpet_broadcast_enter()` calling `reprogram_hpet_evt_channel(..., force=1)` with `IF=0` and `ch->lock` held (`xen/arch/x86/hpet.c`) | 747-763 (line 762) | 755-771 | 747-763 | 747-763 | 755-771 |
| `lapic_timer_init()` selecting `hpet_broadcast_enter` when `!X86_FEATURE_XEN_ARAT` (`xen/arch/x86/acpi/cpu_idle.c`) | 111-122 | same logic | same logic | same logic | same logic |

Qubes patches: none touch `xen/arch/x86/hpet.c`. This is upstream code.

## What is wrong

- Every HPET broadcast channel sets `ch->shift = 32` (`hpet.c:636`). In `ns2ticks()`, `(uint64_t)nsec * ch->mult` is a 64-bit multiply; shifting a 64-bit unsigned integer right by `32` produces a value in `[0, UINT32_MAX]`. Therefore `if ( delta > UINT32_MAX )` (`hpet.c:169`) is unreachable dead code.
- For any `delta >= (1ULL << 64) / ch->mult` nanoseconds (~300 s on a 14.318 MHz HPET, ~179 s on 24 MHz, ~42.95 s on 100 MHz), the 64-bit product wraps modulo `2^64`, and `ns2ticks()` returns a wrapped tick count in `[0, UINT32_MAX]`.
- Whenever `(delta_ns * ch->mult) mod 2^64 < 2^32`, `ns2ticks()` returns `0`.
- In `hpet_next_event(0, ch->idx)` (`hpet.c:139`), `(cmp + 2 - cnt) > 0` is always true (at least `2 > 0`), so it always returns `-ETIME`.
- In `reprogram_hpet_evt_channel()` with `force == 1` (`hpet_broadcast_enter()`, called with interrupts disabled and `ch->lock` held), `do { ret = hpet_next_event(delta, ch->idx); delta += delta; } while ( ret && force );` (`hpet.c:175-178`) doubles `0` to `0` indefinitely, spinning forever with `IF=0` and `ch->lock` held. Any other CPU calling `handle_hpet_broadcast()` or `hpet_broadcast_enter()` then deadlocks on `ch->lock`.
- Fix in words: either perform the nanoseconds-to-ticks scaling in 128-bit arithmetic (e.g., `muldiv64` / `uint128` or checking `nsec >= max_ns` computed from `ch->mult` before calling `ns2ticks()` so the `delta > UINT32_MAX` branch actually runs without overflowing `uint64_t`), and additionally ensure `delta` is never `0` (clamp to at least `1` tick, or break out to the full-cycle branch if `delta == 0` or overflows during doubling) before entering the `while ( ret && force )` loop.

## Who can reach it, with what values

- Any unprivileged guest kernel (HVM, PVH, or PV) that sets a far-future single-shot timer via `VCPUOP_set_singleshot_timer` (or vLAPIC TSC-deadline MSR) and blocks/halts (with `v->is_urgent == 0`, so the pCPU enters a deep C-state `C2`/`C3` calling `hpet_broadcast_enter()`). Note: `SCHEDOP_poll` marks the vCPU urgent and caps idle at C1, so `VCPUOP_set_singleshot_timer` + halt is the direct path.
- Preconditions: Xen `4.22.0`+ (`5eedd1fa1d`), host using HPET broadcast (`!boot_cpu_has(X86_FEATURE_XEN_ARAT)` — pre-ARAT x86 hardware, or Xen booted with `arat=0` / `hpetbroadcast`), deep C-states enabled (`C2`/`C3`), and Xen `watchdog` off (default; `watchdog` arms a 500 ms per-CPU timer preventing far-future `per_cpu(timer_deadline)`).

## Effect

- Demonstrated: complete host hang (3/3 on unmodified `xen44 release`). The idle-entering pCPU loops forever inside `reprogram_hpet_evt_channel()` with `IF=0`, `delta == 0`, `force == 1`, and `ch->lock` held, while other CPUs deadlock in `_spin_lock` inside `handle_hpet_broadcast()`. Availability (DoS) only; no memory corruption or cross-domain data read.

## Versions affected and upstream status

- Affected: Xen `4.22.0` (Qubes R4.4 `main` `4.22.0-1`), `RELEASE-4.22.1`, `stable-4.22` (`59e7e39179`), and `staging` (`779c0514aa`). Introduced by upstream commit `5eedd1fa1d` (22 Jan 2026).
- Not affected: Xen `4.19.6` (Qubes R4.3 `4.19.6-9`), `stable-4.19` (`f671f965a5`), `stable-4.20`, and `stable-4.21` (all retain `MAX_DELTA_NS = 10s`).
- Distinct from `stime2tsc()` overflow (`xen/arch/x86/time.c`, `RECHECK` item 9) and `vhpet` `ASSERT_UNREACHABLE()` (`xen/arch/x86/hvm/hpet.c`, `RECHECK` item 21). No XSA, `xen-devel` fix, or `QubesOS/qubes-issues` ticket covers this defect.

## Security grounds

- Attacker and controlled inputs: any unprivileged guest kernel (HVM, PVH, or PV) setting far-future single-shot timer deadlines via `VCPUOP_set_singleshot_timer` (or vLAPIC TSC-deadline MSR) and halting.
- Boundary crossed: unprivileged guest -> hypervisor availability (complete host hang / spinlock deadlock).
- Precondition: Xen `4.22`+ and HPET broadcast active (`!X86_FEATURE_XEN_ARAT` or `arat=0 hpetbroadcast`), deep C-states (`C2`/`C3`) enabled, `watchdog` off. Most modern CPUs (including typical Qubes OS hardware) have ARAT and do not use HPET broadcast by default.
- Effect: permanent host hang with `IF=0` and `ch->lock` held.
- Grades: Qubes threat model `bug:low` (DoS-only host hang, affects unreleased R4.4 / Xen 4.22 only, and requires `!X86_FEATURE_XEN_ARAT` or `arat=0 hpetbroadcast`). Xen `AGENTS.md` 5.1: `yes` (unprivileged guest hangs released Xen `4.22.0`/`4.22.1` on security-supported non-ARAT hardware or `hpetbroadcast` hosts).

## Evidence tier and claim limits

- Evidence tier: **reproduced live in a nested lab on unmodified release Xen 4.22.0** (`XL-025`), 3/3 independent VMs (`16 s`, `40 s`, `16 s`), plus clean `xen43 release` unaffected control (`250,000` iterations, `0` hangs).
- Builds and KSM state:
  - `xen44 release` (`Xen 4.22.0` + 64 `qubes-vmm-xen` `main` patches, unmodified, `debug=n`, `build_id` `4d65352013e26a85327393fa0e6cd257e0600d1b`, `XEN_ARGS="arat=0 hpetbroadcast"`), host KSM `0`, dom0 KSM `0`, QEMU `mem-merge=off`.
  - `xen43 release` (`Xen 4.19.6` + 84 `qubes-vmm-xen` `release4.3` patches rel 9, unmodified, `debug=n`, `build_id` `2b40b081744b307f192b91d250575de2a446fa9b`, `XEN_ARGS="arat=0 hpetbroadcast"`), host KSM `0`, dom0 KSM `0`, QEMU `mem-merge=off`.
- Observed results:
  - `xen44 release` Runs 1–3: host froze at `16 s`, `40 s`, and `16 s`. Two QEMU QMP register+stack snapshots taken 5 seconds apart while the host was unresponsive confirmed `CPU#2` remained inside `reprogram_hpet_evt_channel` (`IF=0`, `RDX=0` [`delta`], `R9=1` [`force`], call stack `reprogram_hpet_evt_channel -> hpet_broadcast_enter -> acpi_processor_idle -> idle_loop`, identical `RSP` and `expire` while HPET counter advanced by `5.05 s`) and `CPU#0` remained deadlocked in `_spin_lock+0x32` (`IF=0`, stack `_spin_lock_irqsave -> handle_hpet_broadcast -> hpet_legacy_irq_tick -> timer_interrupt -> do_IRQ`).
  - Supporting debug probe on `xen44 debug` directly logged `d_ns=10732307243640710 ticks=4294940304 (< UINT32_MAX)` with `mult=429496729 shift=32`.
  - `xen43 release` control: completed all `250,000` sweep iterations (`1,052,090` C2 `SYSIO` entries) with no hang.
  - Normal-use check: stock `test-hvm64-example` (`SUCCESS`) and 50/100/200 ms single-shot timers woke cleanly under `arat=0 hpetbroadcast` before every run.
- Claim limits: `arat=0 hpetbroadcast` was passed on the nested KVM host (which exposes ARAT) and ACPI C2 was uploaded via `XENPF_set_processor_pminfo`; the arithmetic overflow depends solely on `ns2ticks()` and HPET broadcast mode, not on CPU microarchitecture.

## Verification steps

1. Boot unmodified Xen `4.22.0` (or `staging`) with `arat=0 hpetbroadcast` and deep C-state (`C2`/`C3`) enabled, with Xen `watchdog` disabled.
2. Run a single-vCPU HVM64 guest (pinned to a dedicated pCPU, e.g. CPU 2, with dom0 pinned off that pCPU) that arms single-shot timers via `VCPUOP_set_singleshot_timer` sweeping deadlines across one `2^32`-tick HPET wrap boundary (`(1ULL << 64) / ch->mult` ns) and executes `hlt`. (A simpler non-destructive unit/diagnostic check passes a deadline `> (1ULL << 64) / ch->mult` ns into `reprogram_hpet_evt_channel()` and checks whether `delta > UINT32_MAX` is ever taken.)
3. Pre-fix expected result: on Xen `4.22.0`/`staging`, the `delta > UINT32_MAX` branch is never taken, and when the wrapped tick count hits `0` at `hpet_broadcast_enter()`, the host hangs permanently inside `reprogram_hpet_evt_channel()` (`IF=0`, `delta=0`) while other CPUs deadlock on `ch->lock`. On Xen `4.19.6`, the sweep completes without hanging.
4. Post-fix expected result: far-future deadlines take the full-cycle comparator path without 64-bit multiplication wrap, and the 250,000-iteration sweep completes cleanly with normal short timers unaffected.

## Internal notes (do not include in public mail or issue)

- Wave lead: `V-020-01` (variant found by `XV-020` from `X44-0186-01`, lab `XL-025`).
- Lab logs: `R/XL-025/LAB.md`, `R/XL-025/logs/V-020-01-r44-run{1,2,3}.log`, `R/XL-025/logs/V-020-01-r43-control.log`, `R/XL-025/logs/V-020-01-debug-probe.serial.log`.
