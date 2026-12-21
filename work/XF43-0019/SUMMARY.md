# Summary — XF43-0019 (`X43-0019`: `xen/arch/x86/hvm/hvm.c:2872-4246`)

## Counts

- Chunk: `X43-0019` (tree `r43`, Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9, class `G`, lines `2872-4246`)
- Functions reviewed: `32` (`32` built, `0` skipped)
- `clean`: `26`
- `lead`: `6` function rows (`hvm_msr_read_intercept`, `hvm_msr_write_intercept`, `hvm_latch_shinfo_size`, `hvm_s3_suspend`, `hvm_s3_resume`, `hvm_allow_set_param`), consolidated into `5` distinct leads in `FINDINGS.md` (`hvm_s3_suspend` and `hvm_s3_resume` share one synchronization defect, `X43-0019-04`)
- `unreachable`: `0`
- `not-built`: `0`
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X43-0019 LEDGER.tsv` -> `OK X43-0019 rows=32`
- Incremental timestamps: `LEDGER.times` records all 32 functions in source order from `2026-12-21T05:08:42Z` to `2026-12-21T05:29:52Z`.

## Leads by Confidence

### Defect: High
- `X43-0019-04` (`xen/arch/x86/hvm/hvm.c:4115`, `hvm_s3_resume` / `hvm_s3_suspend`) — `defect: high`, `trigger under Qubes defaults: low`: `hvm_s3_resume()` clears `is_s3_suspended`, resets TSCs, and calls `domain_unpause(d)` without `domain_lock(d)` while `hvm_s3_suspend()` sets `is_s3_suspended = true` before resetting vCPUs and devices under `domain_lock(d)`, causing a `domain_lock`/`vcpu_pause` AB-BA host deadlock and unlocked `hpet_set()` `memset` timer-list corruption if called concurrently. Trigger is `low` under Qubes defaults because `libxl_dm.c:2329` hardcodes `max_vcpus = 1` for stub domains, so a compromised stubdom must race against a concurrent dom0 S3 resume (or run in a multi-vCPU stubdom setup). Same code in `r44` and upstream HEAD `119f9b8f47`; tracker duplicate `X44-0037-04`.
- `X43-0019-01` (`xen/arch/x86/hvm/hvm.c:3620`, `hvm_msr_read_intercept`) — `defect: high`, `trigger under Qubes defaults: low`: `array_index_nospec()` on `uint64_t *fixed_range_base` passes `ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges)` (`88` `u8` elements) instead of `NUM_FIXED_MSR` (`11` `uint64_t` elements), allowing speculative reads up to 616 bytes past `fixed_ranges` into `arch_vcpu`/heap on mispredicted `RDMSR`. Trigger is `low` because it is speculative-only with no demonstrated downstream disclosure gadget. Same code in `r44` and upstream HEAD `119f9b8f47`; tracker duplicate `X44-0037-01`.

### Defect: Medium
- `X43-0019-05` (`xen/arch/x86/hvm/hvm.c:4174`, `hvm_allow_set_param`) — `defect: medium`, `trigger under Qubes defaults: high`: uses `XSM_TARGET` with only `d == current->domain` denial, allowing a 1-vCPU Qubes stub domain (`XSM_DM_PRIV`) to write toolstack-only params (including `HVM_PARAM_IDENT_PT` taking global `domctl_lock`) and re-write write-once `HVM_PARAM_NR_IOREQ_SERVER_PAGES` / `HVM_PARAM_IOREQ_PFN` / `HVM_PARAM_BUFIOREQ_PFN` with `new_value == value` to re-set active `ioreq_gfn` allocation bits in `hvm_set_param()`. Impact shown is limited to target-domain ioreq GFN allocator corruption (`domain_crash(d)`) and `domctl_lock` contention. Same code in `r44` and upstream HEAD `119f9b8f47`; tracker duplicate `X44-0037-05`.
- `X43-0019-02` (`xen/arch/x86/hvm/hvm.c:3752`, `hvm_msr_write_intercept`) — `defect: medium`, `trigger under Qubes defaults: low`: omits `array_index_nospec()` on guest-controlled `msr`-derived fixed and variable MTRR indices passed to `mtrr_fix_range_msr_set()` and `mtrr_var_range_msr_set()`, inconsistent with `hvm_msr_read_intercept()`. Speculative-only hardening gap. Same code in `r44` and upstream HEAD `119f9b8f47`; tracker duplicate `X44-0037-02` / `X44-0041-02`.
- `X43-0019-03` (`xen/arch/x86/hvm/hvm.c:3973`, `hvm_latch_shinfo_size`) — `defect: medium`, `trigger under Qubes defaults: low`: overwrites `d->arch.has_32bit_shinfo` at runtime without locking or checking existing 2-level event channel ports `>= 1024`, tripping `ASSERT(port < max_ports)` in `event_2l.c:76,87` on debug builds when `max_evtchn_port >= 1024`. Trigger is `low` under Qubes defaults because `libxl_create.c:312-313` caps `max_evtchn_port` at `1023` and `CONFIG_DEBUG` is unset in Qubes release Xen. Same code in `r44` and upstream HEAD `119f9b8f47`; tracker duplicate `X44-0037-03`.

## Scope Note Verification (`scope.tsv`)

`scope.tsv`'s class `G` and reachability note for `xen/arch/x86/hvm/hvm.c` are accurate for this chunk, with two additions: (1) `hvm_s3_suspend`, `hvm_s3_resume`, and the default/stubdom branches of `hvm_allow_set_param` are also reachable from an HVM qube's PV64 stub domain (`XSM_TARGET` -> `XSM_DM_PRIV`); (2) the `opt_hvm_fep` block in `hvm_ud_intercept` is compiled out in Qubes (`CONFIG_HVM_FEP` unset), and `hvm_prepare_vm86_tss` is reached only on Intel VT-x when `vmx_realmode` is active.

## Model Record

- Source review, caller/callee tracing, 12-class checklist, upstream/r44/tracker duplicate search, variant search, and internal lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript `/root/.omo/agent/sessions/--srv-lanes-XF43-0019--/2026-12-21T05-05-09-996Z_01a296fd-436c-7e8c-b1c9-2e6d57f52e0e.jsonl`, no refusal fallback).
- No patches, PRs, issues, comments, or public prose were written or queued (source review lane only).
