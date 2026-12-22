# XL-039 Summary

Tested lead `V-033-01` (`xen/arch/x86/apic.c:1314`, `reprogram_timer()` non-TDT LAPIC one-shot branch) in a live nested Xen lab (`xenlab` on `aws`, KSM off, `mem-merge=off`). No fix was written.

## Result

- `LAB V-033-01: reproduced` (code defect reproduced 3/3 times on unmodified `xen43` release and also on `xen43` debug; absent on unmodified `xen44` with upstream commit `4f14d97a62`).
- **Distinction on impact:** The signed 64-bit multiplication overflow `(bus_scale * expire) >> BUS_SCALE_SHIFT` and resulting wrapped `APIC_TMICT` / single early LAPIC timer fire reproduced live across PV64 and HVM64 via both `VCPUOP_set_singleshot_timer` and `HYPERVISOR_set_timer_op` (e.g., `initial_count = 1499935002`, `1499955481`, `1499955565` for `2^46 + 1.5 s` and `2499944029` / `2499943935` / `2499958370` for `2^46 + 2.5 s` / `2^60 + 2.5 s`, instead of `4294967295`, contrasting with immediate `4294967295` saturation on `xen44`). However, the verifier's hypothesized CPU stall / continuous early-firing / `TIMER_SOFTIRQ` livelock did **not** reproduce: once the single early fire (or single retry in the 1-10 ns zero window) crosses below `k * W`, `sar $18` + `min_t(uint64_t, ..., UINT32_MAX)` saturates to `4294967295`, and a co-pinned probe guest on CPU 1 completed 5/5 ticks in ~1.03-1.09 s (`SUCCESS`) in every case. No security or DoS impact was demonstrated.
- Normal-use checks (`test-pv64-selftest`, `test-hvm64-selftest`, and 50 ms `VCPUOP_set_singleshot_timer` delivery on PV64 and HVM64) all passed on the same `xen43` release and debug boots.
- Note on environment setup: `aws` had just been migrated to the new `xenlab` host without prebuilt base images, so this lane built `/srv/qubes-lab/xenlab/images/xen43.qcow2` cleanly under a lock using `/srv/qubes-lab/xenlab/build/mkimage.sh` before running tests. Both throwaway VMs (`XL-039-r43` and `XL-039-r44`) were stopped and their overlays deleted via `xenlab stop`.

## Artifacts (`R/XL-039/` on `aws`)

- `LAB.md`: full verdict, environment/version/KSM records, commands, verbatim traces, normal-use checks, and evidence tier.
- `logs/r43-release-matrix.log`, `logs/r43-release-repeats.log`, `logs/r43-debug-run.log`, `logs/r43-objdump-reprogram_timer.txt`, `logs/r43-serial.log`, `logs/r44-control.log`, `logs/r44-serial.log`.
- `scripts/xl039-tmict/{Makefile,main.c}`, `scripts/qmp_lapic.py`, `scripts/run_r43_tests.sh`, `scripts/run_repeats.sh`, `scripts/run_r44_control.sh`.
- `STATUS`: `done: 1 reproduced, 0 not reproduced, 0 blocked`.

## Models used (from session transcript)

Transcript: `/root/.omo/agent/sessions/--srv-lanes-XL-039--/2026-12-21T18-08-47-679Z_01a299ca-b23f-78f1-bf64-3513286c9608.jsonl` (100% `ai-gateway/gemini/gemini-4-neon`, zero refusal fallbacks).

- Source inspection (`r43`/`r44` `apic.c`, `timer.c`, `domain.c`, `softirq.c`, `sched/core.c`): `ai-gateway/gemini/gemini-4-neon`
- Test harness authoring (`xl039-tmict`, `qmp_lapic.py`, runner scripts; internal test code only, no fix written): `ai-gateway/gemini/gemini-4-neon`
- Live lab execution (`xen43` image build, `xen43` release/debug runs, 3x repeat runs, `xen44` control comparison, normal-use checks, VM cleanup): `ai-gateway/gemini/gemini-4-neon`
- Internal lane reports (`LAB.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon`
