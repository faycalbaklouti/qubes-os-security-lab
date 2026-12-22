# B4 record corrections, 22 December 2026

All four B4 review requests are reflected in the two triage tables and six fact sheets. Five sheets changed. `FACTS-X44-0122-04.md` is an exact copy. `CHANGES.md` answers each review point.

The evidence still supports seven distinct triage rows. Four need no further lab work under the original decisions. Two have conditional fact sheets. V-016-01 remains on hold without a sheet. No priority or route changed.

| Lead | Record | Evidence limit |
|---|---|---|
| X44-0134-01 | `FACTS-X44-0134-01.md` | Missing flush shown, stale access not shown. |
| X44-0155-01 | `FACTS-X44-0155-01.md` | Translation change observed in emulation, not an untranslated device write. |
| V-016-01 | `TRIAGE.md`, `TRIAGE.tsv` only | Re-entry observed, premature return not observed. Both named hosts have one DRHD each. |
| V-016-02 | `FACTS-V-016-02.md` | The diagnostic build identifies the final writer. The stock runs show the device and reassignment results. |
| X44-0122-04 | `FACTS-X44-0122-04.md` | Existing XL-017 timings and exclusions retained. |
| X44-0343-01 | `FACTS-X44-0343-01.md` | Stock memory reads on both releases. Direct register reads only on instrumented 4.22.0. |
| X44-0343-02 | `FACTS-X44-0343-02.md` | Bare-metal result on 4.22.0. The 4.19.6 comparison is source only. |

## Verification scope

The checks used the original B4 records, both B4 review documents, the four lab summaries, XL-016 and XL-042 lab records, XV-018's verdict and the lane transcripts. The source checks used r44, r43, their patch manifests and the three pinned upstream commits listed in `CHANGES.md`. Searches and earlier lab results remain attributed to the original lanes.

The only live hardware checks were read-only inventory queries. The `RMAD` tables independently confirmed one hardware unit each. No new reproduction ran. This lane started no VM or subagent, changed no repository, and posted, mailed and queued nothing. The original records remain separate.

| Inventory host | Boot ID |
|---|---|
| perf3bm | `7824a2b8-eb42-41a8-83e8-a7c58072aefd` |
| perf2bm | `e9a577f1-113b-43c8-89f9-a1968ce39ff8` |
| Source and scratch | `e8ad5338-df7d-4ce8-b79d-67546ebeb636` |
| Delivery | `843bd23c-1911-4b25-977e-80b053fa9928` |

## Model record

| Step | Model in the assistant transcript |
|---|---|
| Original B4 decisions, source review and records | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Independent B4 review of the original records | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| XL-014 and XL-042 lab work | Gemini 4 Neon |
| XL-016 lab work | Gemini 4 Neon, with Gemini 4 Carbon and Claude Opus 5.5 retries. The superseded Astra attempt supplied no test results. |
| XL-017 lab work | Gemini 4 Neon, with Gemini 4 Carbon and Claude Opus 5.5 retries during header review |
| This lane: input reconciliation, source and inventory checks | GPT-6.3 Astra (`openai/gpt-6.3-astra`), including the same-model retry |
| This lane: internal record edits, validation and delivery | GPT-6.3 Astra (`openai/gpt-6.3-astra`) |

The fact sheets retain the original finder and verifier records. This lane made no new finding, wrote no fix or public draft, and ran no exploit or regression test. The independent review covered the original records, not this revision.

## Style check

`style-check --kind issue` checks public issues. These internal records do not pass that check. They retain required model tables, internal identifiers and lab details and do not end with a public disclosure. No file here is a submission. A public draft needs its own disclosure and a clean check.

| Warning | Disposition across the records |
|---|---|
| W11 identifier density | Keep the exact functions, source locations and log references needed to audit each correction. |
| S6 long sentence | Keep the original evidence qualifications and the single-row TSV format. The checker treats consecutive fields as prose. |
| S6 dash or semicolon | Keep separators between branch references and between distinct observations in a single field. |
| S11 parenthetical | Keep version, run-count and build qualifiers next to the corresponding observation. |
| W12 possessive | Keep the original descriptions of which guest, device or wait owns the state. |

skills loaded: clear-human-communication, qubes-code-quality, qubes-description-quality, omo-relay 2026-12-22T12:01:51Z
