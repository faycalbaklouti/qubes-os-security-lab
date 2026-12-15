# XEN-KITS-stime2tsc, answers to round 2

Author of the answers and the revised mail: Claude Opus 5.5, 2026-12-15. Valid critiques: GPT 6.3 Astra and
Gemini 4 Neon. Gemini 4 Carbon timed out (900 s) and counts as not done.

New evidence for round 3 is in `evidence-stime2tsc.md`, section "Added for round 3": the stable comparison, the
SCHEDOP_poll timeout path, the do_set_timer_op() and reprogram_timer() lines, the nearest-timer condition, and the
40-second result with 0.0 s of CPU time.

## Gemini 4 Neon

Blocking:
1. Contradictory clamping sentence and incomplete path list: accepted. The list is now open-ended: "Other guest
   paths reach the same conversion, for example the timeout of SCHEDOP_poll, the Viridian synthetic timers and the
   vLAPIC TSC-deadline MSR." do_poll() passes the timeout to set_timer() unclamped (core.c:1551-1552). The rejected
   alternative is now "Clamping only the single-shot timer hypercall would leave the other paths open." The periodic
   timer at 4 GHz and above isn't named. That case wasn't tested, and its shift isn't confirmed for that frequency.
2. Nearest-timer condition and CPU 0: accepted. The mail says the far timer has to be the nearest timer pending on
   that CPU. It says that in the test the guest stopped its own periodic timer and blocked, and dom0 ran on other
   CPUs. The CPU 0 claim is gone ("I tested CPU 1 only."), and step 1 no longer says "other than CPU 0".

Non-blocking:
- Bare "This": accepted ("The overflow needs ..., and the stall needs ...").
- do_set_timer_op(): accepted ("replaces timeouts more than 2^50 ns ahead with one 100 ms ahead").
- Frequency precision: kept ("between 2 and 4 GHz"; the 13 December unit test covers 2.1 to 6.0 GHz, with a shift of
  two bits up to 3.5 GHz and three at 4.5 and 6.0 GHz).
- "the hypercall": accepted ("the single-shot timer hypercall").
- "my tracker": accepted ("my tracker on GitHub", with the link at the end).
- Filler lead-in: replaced by the inference marker "From the code, I think this is the cause."
- Heavy subject in the scope sentence: accepted ("I checked the other guest paths, ... in the source only.").
- "commit" prefix: accepted.

## GPT 6.3 Astra

Blocking:
1. "That holds when ...": accepted (deleted; the test configuration is described separately).
2. CPU 0 immunity: accepted ("I tested CPU 1 only.").
3. Categorical mechanism: accepted. The mechanism uses "would" and ends with "This would explain why the selftest
   got no CPU time."
4. Branch breakdown without evidence: accepted. The comparison is now in the evidence file and the proof README.
   Both agree: stable-4.22 has the same code, and stable-4.17 to stable-4.21 have older versions with the same
   unchecked shift.
5. Commit attribution and the contradiction: accepted (the 4f14d97a620c attribution is dropped; the clamping
   sentence names the single-shot hypercall).

Non-blocking:
- Route and disclosure: kept.
- Subject: accepted ("x86/time: a far single-shot timer can stop scheduling on a host CPU").
- Heavy test subject: partly accepted ("I tested this on ..." comes before the test description).
- "This needs": accepted.
- "only a PV guest was tested": accepted ("I tested only a PV guest").
- RFC sentence: accepted ("My RFC of 12 December on xen-devel covered only the Viridian timer path.").
- Mechanism intro: accepted (inference marker).
- Source references: kept.
- Evidence placement: kept.
- "no CPU time in 40 seconds": accepted ("timed out after 40 seconds with 0.0 seconds of CPU time").
- Test limitations: kept, with the bare-metal clause.
- Link: kept.
- Models used: kept on one line.
