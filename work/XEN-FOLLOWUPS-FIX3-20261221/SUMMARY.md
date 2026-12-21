# XEN-FOLLOWUPS-FIX3-20261221: summary

In the sandbox copy of the Xen wave's follow-up step (`xenwave_prompts.py`), I fixed the blocking point and both
non-blocking points of the re-review XEN-FOLLOWUPS-REV3-20261221. All 38 tests pass: the 35 of the second round,
unchanged, and 3 new ones. I wrote only in the sandbox, in my scratch on aws2 and in this folder. I started, stopped or
resumed no lane, and posted nothing.

## Results

- A SPOTCHECK.tsv reason that negates "one go" no longer counts a ledger as one-go. On today's data that takes XV-R03's
  three redo lanes (XF43-0010-R, XF44-0217-R, XF44-0249-R) back out of the one-go list, which was the blocking point.
  The rule looks for "not", "never" or an "n't" word at most three words before "one go". On all 254 live SPOTCHECK
  rows it leaves out the same 9 rows as the review's example regex, and unlike that regex it keeps a true note with an
  earlier "not" when no `;` or `.` stands between (CHANGES.md, TESTS.md).
- A SPOTCHECK.tsv row whose lane is not a known finder lane is left out with a warning, as REDO rows are. No live row
  is affected.
- `finders` closes the chunks file. Its output is byte-identical to ORIG's on all 508 chunk rows.
- Each new test fails on ORIG's code for the reason its point names, and one mutation per fix turns only its own test
  red (TESTS.md).
- The read-only dry run at 10:35:38 UTC printed five lab lanes (XL-043 to XL-047), the redo pair XF44-0117-R2 and
  XV-R06, and `labs=5 redo=2 second-pass=0 one-go-not-redone=165`. All 137 files in ledger/ stayed byte-identical, and
  no lock file appeared. With the second round's rule the same data gives 168; the difference is the three XV-R03
  lanes. TESTS.md explains every line.

## Files

This folder holds CHANGES.md, TESTS.md, PATCH.diff (`diff -ru ORIG ledger`, which applies with `patch -p1`),
test_followups.py (a copy of `tests/test_followups.py`), test_followups.diff (against the second round's test file),
SUMMARY.md and STATUS. The code is in /srv/lanes/xenwave/orchestrator/followups-fix3/ on aws2. The arms, the live
report and the dry-run output are in /srv/lanes/XEN-FOLLOWUPS-FIX3-20261221/arms/ and scratch/ on aws2.

## Before the live copy is replaced

- Claude Opus 5.5 wrote this code. The standing rule asks for a review by another model family, with corrections and a
  re-review. A lane can't start one, so that review is still owed. PATCH.diff, test_followups.diff and TESTS.md are
  what it needs.
- Deploying means copying `xenwave_prompts.py` over the live one. No template changes, and the loop's command line
  stays.
- XF44-0117-R2 is live already: it was started on aws2 at 10:15:13 UTC. The sandbox queue is older, which is why the
  dry run lists it and XV-R06. On the live ledger, whose queue holds the lane, the follow-up step skips a redo whose
  lane is queued.
- XL-043 to XL-047 had no lane dir on aws2 or aws at 10:37 UTC.

## Not done (follow-ups)

- A REDO.tsv row that negates "one go" and names no function and no failure would still count as a one-go note and
  get no redo. No live row does that (0 of 93), and the CC template no longer writes one-go ledgers into REDO.tsv.
  Adding `and not NEGATED_ONE_GO_RE.search(reason)` to that condition would close it. I left it out because the brief
  limited the fix to the review's change.
- The coverage script's copy in /srv/lanes/xenwave/orchestrator/coverage-fix2/ matches the brief's words
  `ledgers? written in one go` instead of `ONE_GO_RE`. On the 254 live SPOTCHECK rows it agrees with the new rule
  (245 one-go rows each), so both tools count the same ledgers today.
- The follow-ups of the earlier rounds stay open: the second round's backfill corner case (a lost state file together
  with a lost transcript), the generic note for a redo after a ledger_check failure, and briefs/XF44-0162-R.prompt.md
  without a queue line.

I didn't run style-check: nothing from this lane is posted or published, and these are internal records, as in the
earlier rounds.

## Model record

All 34 assistant messages of this session up to 10:44 UTC ran on one model (anthropic/claude-opus-5-5, reasoning max),
with no refusal fallback. Source: the transcript
`/root/.omo/agent/sessions/--srv-lanes-XEN-FOLLOWUPS-FIX3-20261221--/2026-12-21T10-17-21-583Z_01a2981b-15af-7186-96c5-890a7b04c707.jsonl`.

| Step | Model |
|---|---|
| Reading the review, the code, the tests and the live verifier data (read-only) | Claude Opus 5.5 |
| The three fixes in `xenwave_prompts.py` | Claude Opus 5.5 |
| The 3 tests, the ORIG arm, the mutation arms and the finders comparison | Claude Opus 5.5 |
| Dry run, CHANGES.md, TESTS.md, SUMMARY.md | Claude Opus 5.5 |
| The re-review this answers (REVIEW.md, lane XEN-FOLLOWUPS-REV3-20261221) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh, from that lane's SUMMARY.md) |
| The code it fixes (lane XEN-FOLLOWUPS-FIX2-20261221) | Claude Opus 5.5 (from that lane's SUMMARY.md) |

skills loaded: qubes-code-quality 2026-12-21 10:23 UTC; programming with its Python and testing references 10:27 to
10:29 UTC (no compaction since). I didn't load qubes-description-quality or clear-human-communication, because nothing
here is posted or published.
