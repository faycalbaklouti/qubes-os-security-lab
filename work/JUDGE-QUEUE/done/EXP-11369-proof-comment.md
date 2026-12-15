# EXP-11369-proof-comment: done (judge JQ-11369, 2026-12-14T07:04:30Z)

All five strict gates passed after clarity and accuracy edits. The follow-up measurement comment is live on QubesOS/qubes-issues#11369.

Note on model routing: the initial attempt on `anthropic/claude-opus-5-5` was declined by provider safeguards during intake; this judge turn completed on `ai-gateway/gemini/gemini-4-neon` (thinking xhigh) via refusal fallback, and no model names appear in the public GitHub comment.

## Posted (logged in ACTIONS.md)

| Action | Result |
|---|---|
| comment on `QubesOS/qubes-issues#11369` | https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7690500383 (id `7690500383`, 15,005 chars, 4 `<details>` folds, 1 summary table, 4 `<pre>` blocks, AI disclosure last) |
| live re-fetch + HTML render check | `bodyExactMatch: true`, 4 balanced folds with exact summaries, 1 table (5 rows), 4 code blocks, proof permalink verified, zero unrendered backticks, ends with `Written with AI assistance.` |

## Verified claims and raw-log cross-checks

- **Package & kernel versions:** Verified in `meta.log` / `stock-meta.log` / nested meta logs (`xen-hypervisor-4.19.6-7.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, build-id `0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`).
- **KSM & evidence-tier honesty:** Bare-metal hosts A & B (`Intel Xeon E-2386G`, Rocket Lake, 6 P-cores, `smt=off`, dom0 KSM `0`); nested KVM VMs (L0 host KSM on, QEMU `mem-merge=off`, dom0 KSM `0`); explicitly states no bare-metal Intel 12th-15th Gen hybrid CPU or bare-metal AMD Zen 4/5 CPU exists in this lab.
- **Item 2 (Lazy FPU / `XGETBV(1)`):** Every count verified verbatim against `arm3-eager0-*`, `cleanstock-eager1-*` (sum `0 / 674,916,958`), `amd-fam25-arm1-meta.log`, and `nf6-*` (Arm 2 sum `0 / 8,031,080`). Xen 4.19.6 source verified directly in `xen-4.19.6.tar.gz`: `should_use_eager_fpu()` at `xen/arch/x86/spec_ctrl.c:963-971`, `xstate_all(v)` at `xen/arch/x86/include/asm/xstate.h:125-135`, and `vcpu_restore_fpu_nonlazy()` at `xen/arch/x86/i387.c:222-239`.
- **Item 4 (Intel HWP + HDC):** Verified raw CPUID `00000006:ffffffff -> 0003eff7:00000002:00000009:00000000`, `bootb-hwp-verbose-xldmesg.log` (`HDC supported, enabled`), `bootc-hdc-no-xldmesg.log` (`HDC supported, disabled`), and all six 200 ms cross-core factorial runs (+359.13, +388.72, +264.26, -3.01, -6.75, +5.80 MHz). Verified that `xenpm set-cpufreq-cppc performance` sets `min [51] max [51] energy perf [0]` (`bootc-hdc-no-epp0-synced-slot200.log`).
- **Item 3 (`spec-ctrl=lock-harden` overhead):** Recomputed every 5-run min/median/max and 3-run shared-pCPU mean/range directly from `stock-overhead.log`, `cleanstock-overhead.log`, `bootd-lock-harden-overhead.log`, `boote-eager-fpu0-overhead.log`, `cleanstock-eager1-vcpuswitch.log`, and `arm3-eager0-vcpuswitch.log`.
- **Item 1 (Leaf `0x1F` topology & LLC lower bound):** Verified `nested-topo-leaf1f-proof.log` (`Max Basic Leaf = 0x24`, leaf `0x1F` absent from `xen-cpuid -p`, `detect_extended_topology()` at `xen/arch/x86/cpu/common.c:660-717`, `Pool-0 0,1,2,3,4,5,6,7`, `CPU[00..07] runq=0, sibling={i}, core={0-7}`) and bare-metal 12 MiB L3 runs `llc-cal-slot100.log` (+319.66 cyc, 64/64), `llc-cal-slot50.log` (+269.44 cyc, 64/64), `llc-slot20.log` (45/64), `llc-slot10.log` (42/64).
- **Steer & duplicate check:** `matrix-inbox.jsonl` had zero `:invisiblethingslab.com` messages after `2026-12-13T00:25Z`; live `#11369` was open with 0 comments prior to posting; `ACTIONS.md` had no prior comment on `#11369`.

## Edits made to the lane draft (`comment-11369.md`)

1. **Added explicit security grounds in the opening lines:** Named the attacker (unprivileged ring-3 process in one qube), the crossed boundary (Xen isolation under `smt=off`), the preconditions (shared-pCPU scheduling or shared package power/cache), and defensive-only scope (no memory or secret keys read; overhead only for `lock-harden`).
2. **Fixed corrupted verbatim trace line:** Replaced `(XEN) Runqueue 0: CPU[00]..CPU[07] runq=0, core=-7` (where `{0` had been stripped) with exact verbatim lines `(XEN) CPU[00] runq=0, sibling={0}, core={0-7}` .. `CPU[07]` from `nested-topo-leaf1f-proof.log`.
3. **Removed unpublished SHA-256 live claim:** Dropped the sentence about OpenSSL SHA-256 / `sha_ni` because no SHA-256 raw log is published in `proofs/QubesOS__qubes-issues__11369-xen-mitigations/`.
4. **Removed unsupported `#NM` speed-up speculation:** In `cleanstock-eager1-vcpuswitch.log`, one low run (160.31 ms vs 183.76 and 176.73 ms) drove the 3-run mean difference on `avx50m` while `ctx_avx` went slightly the other way (2016.7 vs 2006.1 ns) and `#NM` exits were not counted; reported ~0% within run-to-run noise and added min-max ranges in the fold.
5. **Clarified `xenpm set-cpufreq-cppc performance`:** Noted that it sets `min=max=51, EPP=0` rather than `EPP=0` alone, matching `bootc-hdc-no-epp0-synced-slot200.log`.
6. **Separated 1T vs 4T lock-harden overhead, added spreads, and fixed `spec_ctrl.c` line range:** Replaced conflated `+0.9% to +1.4% (+24-31 ns)` with explicit 1T (+1.2% / +30.7 ns min) and 4T (+1.4% / +8.4 ns min), noted the HWP `EPP=128` clock dips in 3 of 5 `cleanstock` runs alongside the Boot A full-clock reference, added min-max ranges for `qrexec` and cold boot, and fixed `spec_ctrl.c:964-972` to `spec_ctrl.c:963-971` plus explicit `xstate.h:125-135` and `i387.c:222-239` references grounded in `XCR0=0x2e7` / `INIT_XINUSE=0x2a2`.
7. **Tightened visible prose:** Split multi-clause sentences to 10-34 words with zero bold-headed bullets, em dashes, or AI phrasing.

Full clarity judgement: `/srv/qubes-lab/runs/completion-20261212/JQ-11369/judgements/QubesOS__qubes-issues__11369.md`.
Judged comment copy: `/srv/qubes-lab/runs/completion-20261212/JQ-11369/comment-11369-judged.md`.

## Follow-ups (non-blocking, tracker proof hygiene)

- Four already-published raw logs under `proofs/QubesOS__qubes-issues__11369-xen-mitigations/logs/bare-metal-a/` (`hwp-cal-slot200.log`, `hwp-cal-slot300.log`, `llc-cal-slot100.log`, `llc-cal-slot50.log`) still carry `=== PERF2BM_...` in their header banner (missed by word-boundary scrubbing). The posted GitHub comment does not contain any lab hostname; do not rewrite published history, and scrub `PERF2BM_` only if a new proof commit is ever pushed.
- `proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md` line 40 cites `logs/bare-metal-b/boote2-arm3-*`, while the actual published filenames are `logs/bare-metal-b/arm3-eager0-*`. Our posted comment links the README without that typo.
