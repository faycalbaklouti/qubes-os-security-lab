# Summary — XF44-0268 (Chunk X44-0268)

- **Chunk:** `X44-0268` | tree `r44` (`RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`) | class `D0` | `xen/arch/x86/cpu/mcheck/mce.c:1262-1910` (649 lines, 8 functions)
- **Model used (from session transcript):** `ai-gateway/gemini/gemini-4-neon` (`xhigh`), all assistant turns (no refusal fallback triggered).
- **Steps performed by this model:** class check / reachability trace, line-by-line review of all 8 functions, struct layout verification, upstream and `r43`/tracker duplicate checks, `xenidx.py` caller/variant queries, `LEDGER.tsv` / `LEDGER.times` / `CLASS.md` / `FINDINGS.md` / `SUMMARY.md` / `STATUS` generation, and `ledger_check.py` validation.

## Counts

| Metric | Count |
|---|---:|
| Total functions | 8 |
| `clean` | 0 |
| `lead` (functions with leads; all `code-note`, dom0/host `#MC` only) | 2 (`do_mca`, `mce_action`) |
| `unreachable` | 6 (`x86_mcinfo_dump_panic`, `mc_panic_dump`, `mc_panic`, `mce_delayed_action`, `mce_softirq`, `mce_handler_init`) |
| `not-built` | 0 |
| Distinct leads reported in `FINDINGS.md` | 3 (0 security, 3 `code-note`) |
| Class changes (`D0 -> G`) | 0 (7 dom0/host `#MC` D0; 1 `__init` boot-only inside D0 file) |

## Leads

| Lead ID | Location | Type | Defect | Trigger under Qubes defaults | Confidence | Summary |
|---|---|---|---|---|---|---|
| `X44-0268-01` | `xen/arch/x86/cpu/mcheck/mce.c:1453` | `code-note` | `high` | `low` | `high` | `do_mca(XEN_MC_physcpuinfo)` allocates `log_cpus` for `min(num_online_cpus(), ncpus)` entries (304 B each) without `get_cpu_maps()`, then `on_each_cpu(do_mc_get_cpu_info)` writes all online CPUs out of bounds on the Xen heap |
| `X44-0268-02` | `xen/arch/x86/cpu/mcheck/mce.c:1490` | `code-note` | `high` | `low` | `high` | `do_mca(XEN_MC_msrinject)` never checks `mcinj_count <= MC_MSRINJ_MAXMSRS` (8), causing stack buffer overflow (`MC_MSRINJ_F_GPADDR`) and stack buffer over-read (`x86_mc_msrinject_verify` / `x86_mc_msrinject`) past `struct xen_mc curop` |
| `X44-0268-03` | `xen/arch/x86/cpu/mcheck/mce.c:1762` | `code-note` | `medium` | `low` | `high` | `mce_action()` terminates its loop on `mic->size == 0` instead of `mi_nentries`, reading past `struct mc_info` into uninitialized `xvmalloc_array` slack bytes at `mi + 776` when `x86_mcinfo_reserve()` fills to its miscalculated `end1` |

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0268 LEDGER.tsv`: `OK X44-0268 rows=8`
- All `## LEAD` headers in `FINDINGS.md` verified against `wave_status.py`'s `LEAD_RE`.
- No guest-reachable security paths found; no `JUDGE-QUEUE` items queued (source review only, non-security submissions stopped).
