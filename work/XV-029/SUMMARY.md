# XV-029 summary

I reviewed the 17 leads that the Gemini 4 Neon finder lanes XF43-0019 to XF43-0026, XF43-0102 and XF43-0103 noted in the r43 tree (Xen 4.19.6 with the release4.3 queue at rel 9). All 17 have a verdict line in VERIFY.md. Sixteen of them are r43 copies of leads that earlier verifiers already judged on r44, or of tracker items, and the r43 code matches in every case. One lead needs a lab test, one is refuted, and the review found one new low-impact variant. The sampled clean rows all hold, and no lane needs a redo.

## Verdicts

| Verdict | Leads |
|---|---:|
| duplicate | 15 |
| needs-lab | 1 (X43-0020-01) |
| refuted | 1 (X43-0020-07) |
| code-note | 0 |
| confirmed-source | 0 |

Each duplicate line also gives my own reading of the code. Fourteen read as code-note. That includes X43-0102-01, which I weigh lower than XV-009's needs-lab on the r44 copy because it needs dom0 to bring an SMT sibling online at run time. X43-0022-02, the lazy-FPU XINUSE leak on AMD, is a real cross-domain leak that the tracker already proved on bare metal (EXP-11369-SIDECHAN). For every one of these 15, my reading matches the earlier verdict, except that I'd rate X43-0102-01 lower.

VARIANTS.md has one new location, V-029-01 (code-note). The CPUID-masking and PSR_ASSOC write caches survive S3 the same way `tsc_aux` does, but under Qubes defaults they change nothing. It also lists 11 sites that share a lead's pattern and already have earlier records.

## Spot check and ledgers

The fixed random source (`shuf -n 3 --random-source=<(yes 029)`) gave 26 clean rows: three per lane, except XF43-0021 and XF43-0103, which have two clean rows each, and XF43-0026, which has one. I agree with all 26 (SPOTCHECK.tsv). None of them misses a guest-supplied value.

`ledger_check.py` passes on all ten ledgers. Every LEDGER.times has one line per ledger row, and eight lanes spread their rows over 9 to 21 minutes. Two lanes are borderline:

- XF43-0023 wrote its 54 rows in six writes over 8m10s, with 10 to 13 rows per write. Fifty-three of them are one-line `VMCB_ACCESSORS` functions, so batching them is reasonable. The ledger wasn't written in one go, so I filed no redo.
- XF43-0026's 19 rows fall within 3m32s, which is within the brief's "a few minutes". But each row has its own timestamp, 7 to 21 s after the one before, so the rows were written one at a time. Also, 17 rows are unbuilt stubs that `ledger_check.py` confirms as `built=no`, and its one clean row held in my spot check. I didn't file "ledger written in one go", because that would be untrue here. If you apply the span rule strictly, this is the lane it catches.

REDO.tsv therefore has only its header.

## Points for the orchestrator

- X44-0038-01 (XV-005) and X44-0108-01 (XV-012) name each other as duplicates, so the unlocked foreign p2m walk on a dying domain never got a verdict of its own. The needs-lab on X43-0020-01 covers all three. VERIFY.md describes the observation a test should make: an instrumented debug build that counts stub-domain `HVMOP_get_mem_type` calls overlapping the target's `p2m_teardown()`, with freed table pages poisoned.
- A lab test of X44-0322-01 / X43-0102-01 needs a Zen 1, Zen+ or Hygon family 18h host. amd1bm is Zen 5, which has AMD_SSBD and never takes the legacy path.
- dev-qubes commit 1bb05cbdf6 no longer takes the domctl lock for `HVM_PARAM_IDENT_PT` on hosts with unrestricted guest. r43 and r44 still take it on every Intel HAP host (part of X43-0019-05).
- The altp2m leads depend on the `altp2m` boot option. A read-only `xl info` on perf3bm (Qubes OS 4.3.2, Xen 4.19.6, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd) shows a command line without `altp2m`, `asid=0` or `unrestricted_guest=0`.
- I prepared nothing to send out: no proof folders, no queue items, no texts. So the description style check and the council don't apply to this lane.

## Model record

| Step | Who did it |
|---|---|
| Lead verification, verdicts and reasoning (VERIFY.md) | Claude Opus 5.5 (`claude-opus-5-5`) |
| Variant search: query wording, hit review, VARIANTS.md | Claude Opus 5.5; `xenidx.py` ranks the hits with the Qwen3-Embedding-0.6B index |
| Spot check of clean rows (SPOTCHECK.tsv) | Claude Opus 5.5 |
| Ledger gate and timing check | `ledger_check.py` (no model) and Claude Opus 5.5 |
| All text in this lane folder | Claude Opus 5.5 |

Every assistant message in this session's transcript (`/srv/lanes/XV-029/out.jsonl` on aws2) is `claude-opus-5-5`; no refusal fallback answered any part. The ten finder lanes ran only on `gemini/gemini-4-neon`: from 93 assistant messages (XF43-0021) to 318 (XF43-0019), no other model. So this review comes from another model family.

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication 2026-12-21T05:41Z

## Files

VERIFY.md (verdict lines first), VARIANTS.md, SPOTCHECK.tsv, REDO.tsv (header only), NOTES.md, `variants/` (the 46 raw `xenidx.py` outputs), this SUMMARY.md, and STATUS, written last.
