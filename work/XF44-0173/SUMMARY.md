# Summary — Chunk X44-0173 (`xen/include/xsm/dummy.h:1-786`)

## Counts
- Chunk: `X44-0173` (`r44`, class `G`, `xen/include/xsm/dummy.h:1-786`)
- Total functions: `89`
- `clean`: `69`
- `lead`: `2`
- `unreachable`: `8`
- `not-built`: `10`
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X44-0173 LEDGER.tsv` -> `OK X44-0173 rows=89`

## Leads by confidence
1. **High confidence (defect: high, trigger under Qubes defaults: high)** — `X44-0173-01` (`xen/include/xsm/dummy.h:652`, `xsm_mmu_update`):
   - Unconditional `if ( f != dom_io )` skips `xsm_default_action(XSM_TARGET, d, f)` even when `flags & XSM_MMU_MACHPHYS_UPDATE` is set (`t == NULL`, no `iomem_access_permitted()` check in `MMU_MACHPHYS_UPDATE`). Any default PV64 stub domain can overwrite global host M2P entries (`machine_to_phys_mapping[mfn]`) for all `dom_io`-owned pages (low 1 MiB and E820 holes `< max_page`).
   - Present identically in `r43`, `r44`, and upstream Xen `119f9b8f47`. Note: sibling chunk `XF44-0113` (`xen/arch/x86/mm.c`) also reported the caller side of this same bug (`LEAD X44-0113-04` at `mm.c:4236`); recorded here because the root-cause bypass is in `dummy.h:652`.
2. **Medium confidence (defect: medium, trigger under Qubes defaults: low)** — `X44-0173-02` (`xen/include/xsm/dummy.h:763`, `xsm_xen_version`):
   - The nine-case `XSM_HOOK` arm in `xsm_xen_version()` (`dummy.h:763-773`) returns `xsm_default_action(XSM_HOOK, ...)` without `block_speculation()`, omitting the Spectre-v1 barrier present four lines above (`dummy.h:761`, commit `994f6478a48a`). When inlined into `do_xen_version()` (`xen/common/kernel.c:568`), a guest-trainable branch bypasses `deny` speculatively into `XENVER_commandline` / `XENVER_build_id` without an `lfence`. Sibling omissions exist in `xsm_console_io` (`dummy.h:261-262`, untrainable on x86) and `xsm_pmu_op` (`dummy.h:700-704`, off by default via `opt_vpmu_enabled == 0`).
   - Present in `r43` (6 subops), `r44` (9 subops), and upstream Xen `119f9b8f47`. Not previously reported in `/srv/qubes-lab/tracker`.

## Reachability note check
- `scope.tsv` marks `xen/include/xsm/dummy.h` as `G` ("XSM hooks; with XSM off the dummy policy in dummy.h decides which domain may make each call"). Verified accurate: `# CONFIG_XSM is not set` in Qubes `xen/.config`, so 71 built functions execute directly on guest/stubdom/driver-domain paths, 8 built functions are boot-only, dom0/debug-keyhandler-only, dead code (`xsm_hvm_param_altp2mhvm`), or disabled at runtime (`xsm_pmu_op`), and 10 functions are excluded at build time (`CONFIG_COVERAGE && __clang__`, `CONFIG_KEXEC`, `CONFIG_LATE_HWDOM`, `CONFIG_MEM_PAGING`, `CONFIG_MEM_SHARING`, `CONFIG_ARGO`).

## Model record (from session transcript)
- Every assistant turn in this session ran on `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`), with zero refusal fallbacks:
  - Sequential source review & ledger (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon:xhigh`
  - Bug-class audit (`CHECKLIST.md`): `ai-gateway/gemini/gemini-4-neon:xhigh`
  - Lead analysis, variant search (`xenidx.py`), duplicate & r43 checks (`FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon:xhigh`
  - Verification (`ledger_check.py`) & summary (`SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon:xhigh`
  - Patch / upstream prose / lab tests: none (source review lane only).
