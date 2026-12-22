# Xen instruction-conformance proof handoff

Partial scope: this handoff covers only the Xen x86 instruction-conformance results. It excludes the hypervisor out-of-bounds and scheduler-corruption pages, reproduction steps and evidence. Nothing was published or queued for an upstream action.

## Files

All files are new under `proofs/xenproject__xen__x86emul-pextr-vpcmpestri/`. The proof index and all existing pages are unchanged.

| File | Contents |
| --- | --- |
| `README.md` | Pinned source, native and emulated results, controls, limits and model attribution |
| `staging.txt` | Exact retained staging output lines for the native comparison, every focused emulator case and all controls |
| `qubes-build.txt` | Exact retained cross-check output lines and both result totals |
| `upstream-suite.txt` | Complete, byte-identical upstream suite transcript |

The lab tracker base is `31894c255c221dce97b0ccac5e6f00cb1055a27a`. A normal clone hit an unavailable promisor object. After stopping a stalled shallow-clone attempt, I imported the exact base commit and Git trees into a private checkout without transferring historical blobs.

## Facts checked

- `XEN-S3-S4-S8-GATES-20261222/RESULTS.md`, its `SUMMARY.md` and the two focused logs record 14 of 14 extract mismatches and 4 of 4 string-comparison mismatches. The 12 focused controls passed on both builds.
- The source summary said the upstream suite passed 171 preceding tests. The raw suite log has 159 `okay` lines, 11 `skipped` lines, one mode-change line and one `failed!` line. The proof gives the actual counts and calls the suite incomplete.
- I checked the three source-link ranges against the source files at the pinned staging commit. The test did not exercise a live guest, test a fix or demonstrate a security impact. This lane verified the retained evidence; it did not rerun the emulator.
- The two focused files omit run-label headers and identifying metadata. Every nonblank retained line matched its source bytes in order. The suite transcript matched SHA-256 `f8d0c4fe46b6067d2e9662718f5a598988c2c705d8d32a841fab4b7492c2649a`.

## Checks

- `render_md.py --check` passed. I inspected the desktop and phone previews in light and dark mode and the desktop preview with the trace fold open. The title and table fit the phone view. There is no before screenshot because the page did not exist at the base commit.
- `style-check --kind issue` reported no failures and one `models-line` warning. The warning is for issue bodies; this file is the proof page where the per-step model list belongs. The visible word count is informational.
- `git diff --check` and `git apply --check --index` passed. The four added paths match `FILES.txt`. None matches the lab tracker's ignore rules.
- Council: round 1 plan review by `ai-gateway/gemini/gemini-4-neon` prompted changes to the layout, redactions, validation and attribution. The active goal excludes the other two pages. Round 2 prose review by the same route was clean with zero open reader points. I applied the council's one cut. The final patch matches the text the reader checked apart from stripping the cut's trailing space and regenerating the README blob hash.
- Final patch SHA-256: `17e5566405e86c5607954c0defe6dc9f0ec5a58d266c2a67d7bb94bb03f6c9fc`.

## Models used

| Step | Model |
| --- | --- |
| Source research, original harness and test runs | `ai-gateway/gemini/gemini-4-neon` |
| Evidence comparisons, README and rendered checks | `openai/gpt-6.2-sol` |
| Council plan critique, prose cut and reader check | `ai-gateway/gemini/gemini-4-neon` |

The source and writing lanes' assistant-message metadata confirm Neon and Sol respectively. Both council rounds report the Neon route.

Skills loaded on December 22, 2026 (UTC): clear-human-communication, qubes-code-quality, qubes-description-quality, qubes-submission-council, git, GitHub and visual-qa. The repo-specific quality guide did not exist; I used the tracker's own `AGENTS.md` sections 3 and 4 for the proof layout and evidence rules.

No fix code, fix tests, upstream issue, PR or mail was produced.
