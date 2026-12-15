# Facts for the QubesOS/qubes-issues#11369 body (handoff from EXP-U57 to the issue rework)

Written by Claude Opus 5.5 (EXP-U57) for the orchestrator and the issue-body rework (RESUBMIT-ISSUES-qi-3, whose
draft was never queued). Internal note, not text to post. Evidence: this lane's source-review.md and logs, the
re-run record (proof-for-publish/QubesOS__qubes-issues__11369-recheck/).

1. The live body lists `qubes-vmm-xen` `release4.3 9a0e6ec` and `main 9b0525d` for all four items. The lazy-FPU
   item doesn't apply to `main`: `main` builds Xen 4.22.0 since 735109b (2026-10-15), and Xen 4.22.0 has no lazy
   FPU mode. Upstream commit 70a6abd2cd17 ("x86: Always use eager-fpu", Ross Lagerwall, 2026-03-30, reviewed by
   Andrew Cooper) removed it; it is in RELEASE-4.22.0 and stable-4.22, not in stable-4.19. In 4.22.0,
   `__context_switch()` calls `vcpu_restore_fpu()` (domain.c:2136), which restores XSTATE_ALL (i387.c:175-187).
2. The live body says "A `CR4.PKE=0` guest can read the prior vCPU's `XINUSE` bits". Guests with PKU on read them
   too: in 4.19.6, `xstate_all()` is false for every guest save area (no compaction for guests: xstate.h:40 and
   :125-135, xstate.c:298-314), so `vcpu_restore_fpu_nonlazy()` restores only PKRU and BND state (i387.c:222-237).
   Measured with guest XCR0=0x2e7 and `spec-ctrl=eager-fpu=0`: 64/64 bits at 20 bit/s, 20/20 passive windows.
3. The draft body in RESUBMIT-ISSUES-qi-3 (work/ISSUE-qubes-issues-11369/body.md) says "`xenpm set-cpufreq-cppc
   performance` removes the signal". That is wrong: a receiver that sleeps between short reads still decoded 59 to
   64 of 64 bits at 5 bit/s under `performance` in nine runs on the second Xeon (two stock boots and the boot with
   `cpufreq=hwp:hdc=no`). Only the receiver that keeps its core busy through a 150 ms window per bit went to chance
   with it (34 of 64, twice). With `desired:35` both receivers were near chance: 25 to 33 of 64 in eight runs and
   42 in one for the sleeping receiver, 28 and 29 for the other.
4. Lock hardening cost (if the rework mentions one): in the one-thread dom0 `sched_yield` loop, lock hardening was
   30.8 ns (1.2%) slower than a fresh stock boot, but a stock boot that had been up 21 hours with another test's idle
   qube was as slow, so these runs can't separate a cost of that size from differences between boots. With four
   threads under the performance preset it was 2.7 to 2.9% slower than both stock boots.
5. CPUs that get lazy FPU by default on R4.3.2 (Xen 4.19.6, `should_use_eager_fpu()`, spec_ctrl.c:964-1035): every
   AMD, Hygon and Centaur/Zhaoxin CPU, every Intel CPU outside family 6, and the family-6 Atom models it lists
   (Bonnell through Goldmont Plus and Denverton) and Knights Landing/Mill. Other family-6 Intel CPUs, unlisted
   models included, get eager FPU.
