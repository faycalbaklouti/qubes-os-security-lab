# XV-032 summary

I reviewed the 15 leads that the Gemini 4 Neon finder lanes `XF43-0047` to `XF43-0056` noted in the `r43` tree (Xen 4.19.6 with the `qubes-vmm-xen` `release4.3` queue at rel 9; chunks `X43-0047` to `X43-0056`). Four lanes (`XF43-0049`, `XF43-0053`, `XF43-0054`, `XF43-0056`) noted no leads. All 15 leads have a verdict line at the top of `VERIFY.md`.

## Verdicts

| Verdict | Leads |
|---|---:|
| duplicate | 11 |
| refuted | 4 (`X43-0052-01` to `X43-0052-04`) |
| needs-lab | 0 (1 new variant `V-032-02` in `VARIANTS.md`) |
| code-note | 0 |
| confirmed-source | 0 |

Each duplicate line also records my own reading of the code in `r43`, `r44`, and `dev-qubes` (`119f9b8f47`):

- **4 read as `needs-lab`**, agreeing with the earlier `r44` verifiers: `X43-0048-01` (`X44-0146-01`, `XV-016`), `X43-0050-01` (`X44-0154-01`, `XV-016`), `X43-0051-01` (`X44-0155-01`, `XV-016`), and `X43-0055-01` (`X44-0180-01`, `XV-019`).
- **1 reads as `confirmed-source` (low weight)**, agreeing with `XV-014`: `X43-0047-02` (`X44-0133-01`).
- **6 read as `code-note`**: `X43-0047-01` (`X43-0044-02` / `X43-0044-03`, `XV-031`), `X43-0047-03` (`EXP-U4-04` / `X44-0133-02`, `XV-014`), `X43-0050-02` and `X43-0051-02` (`X44-0154-02`, `XV-016`, plus `r43`'s stray boot-time MSI enable removed upstream by `83187a21fd`), and `X43-0050-03` and `X43-0051-03` (`X44-0154-03`, `XV-016`).
- **4 are `refuted`**: `X43-0052-01` to `X43-0052-04` (`vtd/x86/ats.c`), because ATS is off under Qubes defaults (`ats_enabled` defaults to false; matching `XV-017` on `X44-0159-03` to `X44-0159-05`).

## Variants

I ran 33 `xenidx.py` searches on `r43` (one `similar` and two `query` runs for each of the 11 non-refuted leads; raw output in `variants/xenidx-runs.txt`) and recorded two new locations in `VARIANTS.md`:

- **`V-032-01` (`xen/arch/x86/physdev.c:66`, `refuted`):** `physdev_hvm_map_pirq()` treats `machine_gsi == 0` as "not passed through" while `pt_irq_create_bind()` accepts `machine_irq == 0`. Unreachable under Qubes defaults because `libxl__domain_build_info_setdefault()` defaults `u.hvm.pirq` to `false` (`libxl_create.c:426`), Qubes' libvirt does not enable it, and `hvm_physdev_op()` returns `-ENOSYS` without `has_pirq(d)`.
- **`V-032-02` (`xen/arch/x86/hvm/ioreq.c:171`, `needs-lab`):** Second trigger route into `QubesOS/qubes-issues#11325` using the normal `create -> legacy get_info (disabled) -> decrease_reservation -> enable -> destroy` order. On `r43` (missing `b04114ae2d`), `p2m_remove_entry()` returns `0` on the hole left by `decrease_reservation`, so `hvm_remove_ioreq_gfn()` does not crash the target domain and `destroy` re-inserts the unallocated MFN into the running HVM's EPT/NPT and IOMMU before freeing it. On `r44` / `dev-qubes` (with `b04114ae2d`), `hvm_remove_ioreq_gfn()` calls `domain_crash(d)` but returns `void`, so `ioreq_server_enable()` still sets `s->enabled = true` and a prompt `destroy` still re-inserts the unallocated MFN into the target's P2M/IOMMU before dom0 destroys the domain.

## Spot check and ledgers

Clean rows were sampled reproducibly per lane with:

```sh
grep -v '^#' LEDGER.tsv | awk -F'\t' '$1!="function" && $7=="clean"' > clean.tsv
shuf -n 3 --random-source=<(yes 032) clean.tsv
```

That produced 26 rows: 3 per lane, except `XF43-0048` (1 clean row), `XF43-0052` (2), and `XF43-0053` (2). Sample agreement is **26/26 (`clean`)** in `SPOTCHECK.tsv`. None missed a lead or a guest-supplied value (`check_get_page_from_gfn` itself is clean; its caller-side debug-only `ASSERT_UNREACHABLE` on `-EPERM` is tracked separately as `11327-09` in `XV-014`). Note that `XF43-0048`'s single lead (`domain_irq_to_pirq`, `irq.h:211`) is a macro and therefore has no row in `chunks/X43-0048.tsv` or `LEDGER.tsv`.

`ledger_check.py` passes (`OK`) on all 10 reviewer ledgers (after verifying sha256 checksums against `aws`). Every `LEDGER.times` matches its ledger rows 1:1. Nine lanes wrote one distinct timestamp per row with gaps > 2 s; one lane fails the timestamp spread check and is listed in `REDO.tsv`:

- **`XF43-0050` (redo):** 55 rows share only 7 distinct timestamps over 5m57s (`2026-12-21T05:52:44Z` to `05:58:41Z`, 48 gaps <= 2 s, batches of 5–10 rows stamped per second) inside a 21-minute session (`05:44:34Z` to `06:05:45Z`). Recorded in `REDO.tsv` as `ledger written in one go` (matching `XV-017`, `XV-018`, `XV-024`, `XV-028`).
- **`XF43-0047` (not flagged, borderline):** 6 rows span 4m14s (`05:56:01Z` to `06:00:15Z`) in a 29-minute session (`05:39:04Z` to `06:08:10Z`), but all 6 timestamps are distinct (0 gaps <= 2 s, median gap 36 s, max 96 s), after reading the ~500-line `do_memory_op()` first. Following `XV-029`'s precedent for per-row distinct timestamps on small chunks, I did not file a redo.

## Points for the orchestrator

- **`V-032-02` affects the `#11325` fix design and `r43` backport priority:** Fixing `#11325` only with `enable`/`get_info` ordering checks does not block `V-032-02`, and adding a `p2m_removed` boolean alone does not block it on `r43` without backporting `b04114ae2d`. A complete fix needs a `PGC_allocated` check (or holding ownership until unmap) in `hvm_add_ioreq_gfn()`, error propagation out of `hvm_remove_ioreq_gfn()` so `ioreq_server_enable()` does not set `s->enabled = true` on failure, and backporting `b04114ae2d` to `qubes-vmm-xen` `release4.3`.
- **`X43-0047-01` vs `XV-031`:** `XV-031` completed while this lane was running and judged `X43-0044-02` and `X43-0044-03` as `code-note`. `X43-0047-01` is therefore recorded as `duplicate X43-0044-02` for the `XENMEM_remove_from_physmap` self-race, while `V-032-02` captures the cross-domain `r43` ioreq consequence of the same missing `b04114ae2d` check.
- **No external submissions:** This lane prepared internal review deliverables only (no proofs, patches, PRs, issues, or mails), so council and description style-check gates do not apply.

## Model record

Skills loaded: `qubes-code-quality`, `qubes-code-quality/references/repos/xen.md`, `qubes-description-quality`, `clear-human-communication` (`2026-12-21T06:20:49Z` on `anthropic/claude-opus-5-5`); `qubes-code-quality/references/repos/xen.md` reloaded after refusal-fallback context switch (`2026-12-21T07:33Z` on `ai-gateway/gemini/gemini-4-neon`).

From `/srv/lanes/XV-032/out.jsonl` (started `2026-12-21T06:18:38Z` on `anthropic/claude-opus-5-5` max; Fable unavailable at start per `family.note`):

| Step | Model (provider/model) | Transcript scope |
|---|---|---|
| Setup, lead verification of all 15 leads, `VERIFY.md` draft, `xenidx.py` 33 runs, variant analysis (`V-032-01`, `XENMEM_machphys_mfn_list`, `V-032-02` through ioreq/QEMU/libvirt source checks), 26-row spot-check review, `ledger_check.py`, `LEDGER.times` analysis | `anthropic/claude-opus-5-5` | 111 assistant messages (`06:18:46Z`–`07:30:02Z`; stopped by Anthropic cyber-safeguard refusal while completing `V-032-02` reasoning) |
| Final verification of `V-032-02` (`r43`/`r44` `p2m_remove_entry`, `ept_set_entry`, `domain_crash`), `XV-031` cross-check, firsthand re-read of the 26 sampled clean functions and 10 `ledger_check.py`/`LEDGER.times` checks, targeted line-number/wording updates to `VERIFY.md`, writing `VARIANTS.md`, `SPOTCHECK.tsv`, `REDO.tsv`, `SUMMARY.md`, remote copy to `aws`, and `STATUS` | `ai-gateway/gemini/gemini-4-neon` (thinking xhigh, refusal fallback) | Assistant messages from `07:30:58Z` to completion |

Independence note for the orchestrator: all 15 reviewer leads (`XF43-0047`–`XF43-0056`, Gemini 4 Neon) were independently verified and written into `VERIFY.md` by `anthropic/claude-opus-5-5` (second model family), and all 26 sampled clean rows and 10 ledgers were also reviewed by `anthropic/claude-opus-5-5` prior to the `07:30:02Z` refusal. Because the final wrap-up turn ran on `ai-gateway/gemini/gemini-4-neon` (same family as the finder lanes) via refusal fallback, `V-032-02`'s final write-up and `VERIFY.md`'s small citation/XV-031 updates were completed by Gemini 4 Neon on top of Opus 5.5's code checks.
