# XEN-COVERAGE-FIX-20261221 summary

All 15 points of the Gemini 4 Neon review of xenwave_coverage.py are fixed in the sandbox
(`/srv/lanes/xenwave/orchestrator/coverage-fix/` on aws2): B1 to B9 and N1 to N6, plus the cross-family rule and the
test overrides of task points 3 and 4. CHANGES.md has one paragraph per point.

`tests/test_coverage.py` has 33 hermetic cases (fake lanes under `tmp_path`, `XENWAVE_LAB_HOST=local`). All 33 pass on
the new code and all 33 fail on ORIG/, each B case for the bug it names. Six mutations of the new code turn their
guarding test red. One real run against aws (09:16:51Z) exited 0 with no problems. Its numbers match the reviewer's
manual spot checks wherever the lanes haven't changed since the review, and TESTS.md explains every other difference.

## What changed on the public page (same lane data, ORIG against the fix)

| count | ORIG | fixed |
|---|---|---|
| findings | 11 | 18: XV-001B's 4 confirmed-source and XL-003's 3 reproduced results were missing |
| `no verdict yet` | 93 | 61: XV-001B's and XV-PILOT-C's verdicts were dropped, and 9 calibration leads were counted |
| spot checks sampled / agree / disagree | 1,272 / 1,253 / 19 | 1,259 / 1,252 / 7 |
| verdicts called cross-family | 858 | 742, plus 126 whose verifier's model counts aren't recorded (ORIG counted 116 of those as cross-family) |

## Checks of the brief's facts

- XV-001B covers XF44-0001 to XF44-0010, as the brief says (prompt.md on aws2; `done: 14 leads verified`).
- XV-PILOT-C covers XF44-0096, XF44-0140 and XF44-0085 only. Its prompt.md and VERIFY.md don't mention XFC-0001 to
  XFC-0003, contrary to the brief. The calibration leads are scored only by XFC-SCORE-20261220.

## Not done here, needed before the orchestrator uses the patch

- **Review by another model family.** Claude Opus 5.5 wrote all of this code, and the rule of 17 Dec asks for at least
  one review by another family, with re-review after fixes. Lanes can't start subagents, so this patch still needs
  that review (Gemini or GPT) on the exact files in the sandbox, or on PATCH.diff applied to ORIG/.
- **Follow-ups outside this file** (CHANGES.md lists them): followups records no model counts for second passes or
  XV-PILOT* lanes, so their verdicts show as `unknown`. The followups fix lane is changing `ONE_GO_RE`; the collector
  still works with the new pattern.

## Records (R/XEN-COVERAGE-FIX-20261221/ on aws)

CHANGES.md, TESTS.md, PATCH.diff (applies to ORIG/ with `patch -p1` and reproduces both final files), SUMMARY.md,
`real-run/coverage.json` and `real-run/coverage.md` from the final real run, and STATUS. The read-only copy of the lane
files from the run (09:16:50Z, 24 MB) stays in scratch at `/srv/lanes/XEN-COVERAGE-FIX-20261221/tmp/snap-before` on
aws2, for re-checking TESTS.md.

## Model of each step (from this lane's transcript)

The session file has 43 assistant messages, all from `anthropic/claude-opus-5-5` (reasoning max). No refusal fallback
answered any turn.

| step | model |
|---|---|
| reading the review, the code and the templates; read-only survey of the live lanes on aws | anthropic/claude-opus-5-5 |
| checking XV-001B's and XV-PILOT-C's prompts and records | anthropic/claude-opus-5-5 |
| fix code (xenwave_coverage.py) | anthropic/claude-opus-5-5 |
| tests (tests/test_coverage.py), the ORIG comparison and the mutations | anthropic/claude-opus-5-5 |
| real run against aws and the snapshot comparison | anthropic/claude-opus-5-5 |
| CHANGES.md, TESTS.md, SUMMARY.md | anthropic/claude-opus-5-5 |
| review by another family | not done (see above) |

## Lane notes

- Skills loaded: programming, with its Python and testing references (09:03Z). The Qubes code and description skills
  don't apply here: the collector is our own tool, not a Qubes repository, and nothing from this lane is posted. For
  the same reason style-check wasn't run on these internal records.
- Nothing was prepared for submission (no PR, issue, comment or mail), so there's no duplicate to check and no
  proof-for-publish folder.
- Writes: only the sandbox on aws2, scratch under /srv/lanes/XEN-COVERAGE-FIX-20261221/, and this record folder on
  aws. On aws everything else was only read (tar of lane files, ssh reads).
