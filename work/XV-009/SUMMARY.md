# XV-009 summary

Every lead raised across `XF44-0078`, `XF44-0079`, `XF44-0080`, `XF44-0081`, `XF44-0082`, `XF44-0083`, `XF44-0269`, `XF44-0270`, `XF44-0274`, and `XF44-0322` (15 leads in all; six lanes raised none) has a code-based verdict in `VERIFY.md`: `0` `refuted`, `8` `code-note`, `3` `needs-lab`, `0` `confirmed-source`, and `4` `duplicate`. All 14 sampled `clean` rows across the six lanes that have `clean` entries hold up (`14/14` agreement, `100%`), all ten `LEDGER.tsv` files pass `ledger_check.py`, all ten `LEDGER.times` logs are present and spread appropriately over their sessions, and `REDO.tsv` has only its header (`0` redos).

## Verdicts across the 15 leads

| Verdict | Count | Leads |
|---|---:|---|
| `refuted` | 0 | |
| `code-note` | 8 | `X44-0078-04`, `X44-0078-05`, `X44-0078-06`, `X44-0078-07`, `X44-0078-09`, `X44-0078-10`, `X44-0078-11`, `X44-0078-12` |
| `needs-lab` | 3 | `X44-0078-02`, `X44-0078-03`, `X44-0322-01` |
| `confirmed-source` | 0 | |
| `duplicate` | 4 | `X44-0078-01` (XSA-542 / `CVE-2026-142563` / tracker `11327-06`), `X44-0078-08` (tracker Advisory 37 patch `0006` / upstream `staging` `867580e850`), `X44-0079-01` (`X44-0078-02`), `X44-0270-01` (`XV-003` `V-003-03` / `XF44-0026` `X44-0026-01`) |

| Lane | Chunk | Leads | Breakdown |
|---|---|---:|---|
| `XF44-0078` | `X44-0078` | 12 | 2 `needs-lab`, 8 `code-note`, 2 `duplicate` |
| `XF44-0079` | `X44-0079` | 1 | 1 `duplicate` (`X44-0078-02`) |
| `XF44-0080` | `X44-0080` | 0 | no leads raised |
| `XF44-0081` | `X44-0081` | 0 | no leads raised |
| `XF44-0082` | `X44-0082` | 0 | no leads raised |
| `XF44-0083` | `X44-0083` | 0 | no leads raised |
| `XF44-0269` | `X44-0269` | 0 | no leads raised |
| `XF44-0270` | `X44-0270` | 1 | 1 `duplicate` (`XV-003` `V-003-03`) |
| `XF44-0274` | `X44-0274` | 0 | no leads raised |
| `XF44-0322` | `X44-0322` | 1 | 1 `needs-lab` |

## Items marked `needs-lab` and variants

- **`X44-0078-02` (`xen/arch/x86/x86_emulate/x86_emulate.c:8392`, also `X44-0079-01` at `:8615` and `V-009-01` / `X44-0075-03` at `fpu.c:486`):** `x86_emulate()`'s local `stub.func` remains `NULL` when `x86emul_fpu()` or `x86_emul_rmw()` (`rmw_cmpccxadd`) returns `X86EMUL_stub_failure` (both helpers also skip `put_stub(stub)`). Any non-`#MF`/non-`#XM` stub exception reaches `gprintk(XENLOG_INFO, "  stub: %15ph\n", stub.func)` (`8391-8392`), which calls `vsnprintf()` under `console_lock` before log-level filtering (`console.c:1013-1017`) and dereferences `NULL` in `vsprintf.c:377` (host panic). Present in `r44` and `dev-qubes` `119f9b8f47` (`r43` lacks `rmw_cmpccxadd` but has the `x86emul_fpu()` path). Lab check needed: determine whether Qubes libvirt `<cpu mode='host-passthrough'>` exposes opt-in `CMPCCXADD` (`/*a */`) and whether `s->vex.x == 0` in `rmw_cmpccxadd` or firmware-enabled `MSR_TEST_CTRL.SPLITLOCK_DETECT` triggers a non-`#MF`/`#XM` stub fault.
- **`X44-0078-03` (`xen/arch/x86/x86_emulate/x86_emulate.c:7208`):** `pextr:` (`pextrb`/`pextrw`/`vpextrb`/`vpextrw`) writes 1 or 2 bytes into `dst.val` using write-only `"=m" (dst.val)` without zeroing `dst.val` before 4-byte GPR writeback (`8312`). Present identically in `r43`, `r44`, and `dev-qubes` `119f9b8f47`, reachable from any default 2-vCPU HVM/PVH qube on any `SSE4.1` host. Lab / binary check needed: inspect the compiled Qubes `xen-syms` disassembly of `x86_emulate()` around `pextr:` and run an isolated emulation check to see whether GCC 14 `-O2` dead-store-eliminates the earlier `dst.val` store (disclosing 2-3 bytes of uninitialized Xen Ring-0 stack to the guest) or leaves stale guest GPR bytes in bits `31:8`/`31:16`.
- **`X44-0322-01` (`xen/arch/x86/cpu/amd.c:700`) and variant `V-009-02` (`xen/arch/x86/cpu/hygon.c:40`):** on AMD Family 17h Zen 1/Zen+ and Hygon Family 18h SMT hosts lacking `AMD_SSBD` (`opt_ssbd=0`), `amd_init_ssbd()` writes core-shared `MSR_AMD64_LS_CFG[10]` during runtime `cpu_up()` without taking `ssbd_ls_cfg[core].lock` or checking `status->count` (and before topology setup). Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. While Qubes sets `smt=off` by default and CPU online is dom0-initiated (`XSM_PRIV`), `cpu_up_helper()` (`smp.c:424-439`) completes `cpu_up()` before enforcing `!opt_smt`, and an HVM/PVH guest on sibling 0 toggling `MSR_VIRT_SPEC_CTRL` races `amd_init_ssbd()` on sibling 1 to silently clear SSBD (desyncing `status->count`) or crash Xen via `BUG_ON` (`amd.c:780`) / `panic` (`amd.c:703`).
- **`VARIANTS.md`:** 8 `xenidx.py similar` and 30 `xenidx.py query` runs (saved in `xenidx-runs.txt`) plus targeted greps identified 3 variant locations outside our ten chunks: `V-009-01` (`fpu.c:486`, `duplicate XF44-0075 X44-0075-03`), `V-009-02` (`hygon.c:40`, `needs-lab`), and `V-009-03` (`viridian.c:358`, `duplicate XF44-0052 X44-0052-01`).

## Clean-row sample, ledger gate, and `LEDGER.times`

Sampled reproducibly per lane with `shuf -n 3 --random-source=<(yes 009)` on `verdict == "clean"` rows:

| Lane | Total rows | Clean rows | Sampled functions | Agree | `ledger_check.py` | `LEDGER.times` (rows / distinct ts / span) | `LEDGER.tsv` sha256 |
|---|---:|---:|---|---:|---|---|---|
| `XF44-0078` | 1 | 0 | *(none: 1 lead; `CASES.tsv` covers cases)* | 0/0 | `OK X44-0078 rows=1` | 1 / 1 / 0.00 min (single-fn chunk) | `409a834892d5da5b31b514c8046d804765987335890ed30624df6b2fcc7b67b6` |
| `XF44-0079` | 3 | 0 | *(none: 1 lead, 1 unreachable, 1 not-built)* | 0/0 | `OK X44-0079 rows=3` | 3 / 3 / 0.95 min | `02e2b6a98e890881bb327d3d16a6d4f0e6baff6397e670052088f01d8a4de74d` |
| `XF44-0080` | 10 | 10 | `is_x86_system_segment`, `decode_gpr`, `x86_emul_pagefault` | 3/3 | `OK X44-0080 rows=10` | 10 / 10 / 6.02 min | `88457e45ed7f941f77c682c89ec8bcdc5b643ae44bac4d4b9f2adc37da33b3c6` |
| `XF44-0081` | 24 | 15 | `handle_xsetbv`, `expand_xsave_states`, `set_xcr0` | 3/3 | `OK X44-0081 rows=24` | 24 / 19 / 19.27 min | `2eede5b529724aab6a2a0c356f8122538a4074bc71c5e6f5fd34ac2bc8be24f7` |
| `XF44-0082` | 2 | 0 | *(none: 2 unreachable)* | 0/0 | `OK X44-0082 rows=2` | 2 / 2 / 0.25 min (1 fn + 1 macro) | `11fcad115498eb964aed5bd6c429eb5f92927a8ae27f42a89f4f55a94718bd00` |
| `XF44-0083` | 4 | 1 | `cpu_policy_xcr0_max` | 1/1 | `OK X44-0083 rows=4` | 4 / 4 / 3.15 min | `d14460de2e5ff79ca5099de72529b275188677e6f6a6f3871441d4502ddad9be` |
| `XF44-0269` | 14 | 3 | `mce_vendor_bank_msr`, `mce_bank_msr`, `vmce_has_lmce` | 3/3 | `OK X44-0269 rows=14` | 14 / 14 / 6.77 min | `9adf38f3cef3b32db5622f06421eed3084f577aac7658ff678f529e988f33711` |
| `XF44-0270` | 39 | 0 | *(none: 37 unreachable, 2 lead)* | 0/0 | `OK X44-0270 rows=39` | 39 / 10 / 8.57 min | `ec18bbb3055f9b46a51670b0758e9172690914b31efe0f100f288324f142dd15` |
| `XF44-0274` | 42 | 1 | `is_var_mtrr_overlapped` | 1/1 | `OK X44-0274 rows=42` | 42 / 42 / 4.90 min (8 sequential waves) | `15e6b07ee0b730bfcdcc4ea386ba4f8681b7ec11f690988b086878be1c619406` |
| `XF44-0322` | 35 | 7 | `cpu_has_amd_erratum`, `amd_ctxt_switch_masking`, `core_set_legacy_ssbd` | 3/3 | `OK X44-0322 rows=35` | 35 / 35 / 13.62 min | `acb3671a25ddd0cdc3ad67b578a30c4c83700f7c2a639ab744c7f0ce66ebdde9` |

Overall sample agreement: **14 / 14** (`100%`). `REDO.tsv` contains only its header line (`0` redos).

## Models used and cross-family independence record

From `/srv/lanes/XV-009/out.jsonl` (`message_end` events) and the ten reviewer transcripts (`/srv/lanes/XF44-{0078..0083,0269,0270,0274,0322}/out.jsonl`):

- **Reviewer lanes (`XF44-0078`..`0083`, `0269`, `0270`, `0274`, `0322`):** `ai-gateway/gemini/gemini-4-neon` on every assistant message across all ten lanes (`51, 40, 46, 94, 29, 45, 40, 36, 38, 89` messages respectively).
- **Setup, transcript model audit, and initial `X44-0078-01` FPU/CR0.TS inspection:** `anthropic/claude-opus-5-5` (12 `toolUse` assistant messages, followed by 1 `error` stop from Anthropic cyber safeguards).
- **Independent source verification of all 15 leads, `r43`/`dev-qubes`/XSA/tracker duplicate search, 8 `xenidx.py similar` + 30 `xenidx.py query` variant searches, `ledger_check.py` / `LEDGER.times` checks, 14-row clean-function spot check, and deliverable assembly (`VERIFY.md`, `VARIANTS.md`, `SPOTCHECK.tsv`, `REDO.tsv`, `SUMMARY.md`, `NOTES.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (refusal fallback, thinking `xhigh`).
- **Cross-family note for the orchestrator:** Because Anthropic cyber safeguards stopped `claude-opus-5-5` during the first lead and refusal fallback completed verification on `ai-gateway/gemini/gemini-4-neon`, the verdicts, variant search, and spot checks ran on the same model family as the finder lanes. Although every lead and sampled function was checked directly against the `r44`, `r43`, and `dev-qubes` source and caught three upstream/tracker/sibling duplicates missed by the finders (`X44-0078-01` -> XSA-542, `X44-0078-08` -> Advisory 37 / `staging` `867580e850`, `X44-0270-01` -> `XV-003` `V-003-03`), any `needs-lab` lead (`X44-0078-02`, `X44-0078-03`, `X44-0322-01`, `V-009-02`) forwarded to lab work, patches, or reporting still requires cross-family review.
