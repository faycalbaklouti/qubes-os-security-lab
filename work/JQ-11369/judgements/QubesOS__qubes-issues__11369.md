# Clarity & Priority Judgement: QubesOS/qubes-issues#11369 (comment)

- **Date:** 2026-12-14T07:04:30Z
- **Judge lane:** `JQ-11369` (completed on `ai-gateway/gemini/gemini-4-neon` xhigh after `anthropic/claude-opus-5-5` safeguard refusal during intake)
- **Target:** `QubesOS/qubes-issues#11369` (`Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:mid]`, open, 0 comments before posting)
- **Proof commit:** `99b92ef5ef15d435a6ba95a9e36c53d31b7c1a99`
- **Decision:** **POSTED** (edited for accuracy, security-grounds clarity, and prose discipline) -> https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7690500383

## Maintainer-view assessment

1. **What a busy Qubes maintainer needs first:** Whether real-hardware data changes the default-setting decisions on `#11369` (which currently says "source-level observations; no live exploit or real-hardware benchmark was run"), under what exact threat model, and on which hardware. The opening three paragraphs answer all three in plain English, including the exact hardware absent from the lab (no bare-metal Intel hybrid or AMD Zen 4/5).
2. **Value of the two empirical surprises:** First, `spec-ctrl=eager-fpu=1` costs ~0% on bare metal while closing a broader `XGETBV(1)` leak that persists even with PKRU enabled (`XCR0=0x2e7`) due to non-compacted XSAVE (`xstate_all(v) == false`). Second, `cpufreq=hwp:hdc=no` alone does NOT close the +359..389 MHz cross-core frequency channel on Rocket Lake (even with Turbo off it stays +264.3 MHz, 64/64), so maintainers don't waste effort shipping `hdc=no` expecting frequency isolation.
3. **Defects caught and fixed before posting:**
   - Corrupted verbatim line `core=-7` in the topology fold -> fixed to exact `(XEN) CPU[00] runq=0, sibling={0}, core={0-7}` .. `CPU[07]`.
   - Unpublished OpenSSL SHA-256 / `sha_ni` live claim -> removed (no published raw log).
   - Unsupported `#NM` speed-up explanation for 3-run `avx50m` spread -> removed; reported ~0% within noise with exact min-max ranges.
   - Missing `min=max=51` detail on `xenpm set-cpufreq-cppc performance` -> added so causal attribution is exact.
   - Conflated 1T ns and 4T % on `lock-harden` overhead + unmentioned HWP `EPP=128` clock dips in `cleanstock` -> separated 1T/4T cleanly, noted the clean-stock clock dips and Boot A reference, added `qrexec`/boot spreads.
   - `spec_ctrl.c:964-972` -> corrected to `spec_ctrl.c:963-971`; added `xstate.h:125-135` and `i387.c:222-239`.
   - Missing security grounds in opening lines -> added explicit attacker, boundary, preconditions, and defensive-only scope.
4. **Trace folds:** Kept 4 focused folds (one per evaluation area), total length 15,005 chars (well under 65k), zero duplicated logs, all key numbers visible in the 4-row table above the folds, and full raw logs linked at pinned commit `99b92ef5ef15d435a6ba95a9e36c53d31b7c1a99`.
