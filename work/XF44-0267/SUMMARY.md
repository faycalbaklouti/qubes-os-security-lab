# Summary for XF44-0267 (`X44-0267`)

Chunk: `X44-0267` | tree `r44` | class `D0` | `xen/arch/x86/cpu/mcheck/mce.c:1-1261` | 39 functions | 1,261 lines.

## Counts

- Functions audited: 39
  - `clean`: 0
  - `lead`: 6 (all `code-note` memory-safety defects in dom0/hardware paths; 0 security leads)
  - `unreachable`: 33 (dom0-only, boot-only, or host-hardware-only)
  - `not-built`: 0
- Leads in `FINDINGS.md`: 5 (`code-note` only; 0 attacker-reachable security leads)
  - `X44-0267-01` (`mce.c:668`, `mca_cap_init`): `code-note` - unsynchronized `mcabanks_free(xchg(&mca_allbanks, all))` UAF hazard (`defect: medium`, `trigger under Qubes defaults: low`)
  - `X44-0267-02` (`mce.c:835`, `x86_mcinfo_reserve`): `code-note` - `end1` adds `sizeof(struct mc_info)` to `mi->mi_data` (+8 bytes past `struct mc_info`), allowing an 8-byte OOB write and `XEN_MC_fetch` truncation (`defect: medium`, `trigger under Qubes defaults: low`)
  - `X44-0267-03` (`mce.c:943`, `x86_mcinfo_dump`): `code-note` - unbounded `x86_mcinfo_next()` loop reads `mic->size` past `struct mc_info` into uninitialized `xvmalloc_array` `mctelem` padding (`defect: medium`, `trigger under Qubes defaults: low`)
  - `X44-0267-04` (`mce.c:973`, `do_mc_get_cpu_info`): `code-note` - Xen heap buffer overflow writing `log_cpus[cindex]` (304B per entry) when dom0 calls `XEN_MC_physcpuinfo` with `0 < ncpus < num_online_cpus()` or races with CPU online (`defect: high`, `trigger under Qubes defaults: low`)
  - `X44-0267-05` (`mce.c:1132`, `x86_mc_msrinject_verify` and `x86_mc_msrinject`): `code-note` - missing `mcinj_count <= MC_MSRINJ_MAXMSRS` (8) upper bound causes unbounded Xen stack OOB reads past `curop` (and stack OOB writes in `do_mca` `MC_MSRINJ_F_GPADDR` in chunk X44-0268) (`defect: high`, `trigger under Qubes defaults: low`)
- Class changes in `CLASS.md`: 0 (all 39 functions remain D0; no guest, stub domain, or driver domain reaches any function in this chunk under Qubes defaults).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0267 LEDGER.tsv`: `OK X44-0267 rows=39`.
- All 5 `## LEAD` headers in `FINDINGS.md` checked against `wave_status.py`'s `LEAD_RE`.
- All 5 leads verified unfixed in `r43`, `r44`, and upstream `QubesOS/xen` `HEAD` (`119f9b8f47`), with no entries in `xsa-history.tsv` or `/srv/qubes-lab/tracker`.

## Models used (from session transcript)

- Source audit, class check, ledger creation, upstream duplicate checks, and lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; zero refusal fallbacks, 100% of assistant turns in `/root/.omo/agent/sessions/--srv-lanes-XF44-0267--/2026-12-21T06-24-48-731Z_01a29746-2e5b-7151-b38d-a2cf9b0465e7.jsonl`).
