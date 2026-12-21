# XEN-FOLLOWUPS-FIX2-20261221: summary

In the sandbox copy of the Xen wave's follow-up step (`xenwave_prompts.py`), I moved the lab lines to Gemini 4 Neon
xhigh and fixed the six non-blocking points of the re-review XEN-FOLLOWUPS-REV2-20261221. All 35 tests pass: the 24 of
the first round and 11 new ones. I wrote only in the sandbox, in my scratch on aws2 and in this folder. I started, stopped
or resumed no lane, and posted nothing.

## Results

- Lab lines from `lab` and from `followups` now carry `ai-gateway/gemini/gemini-4-neon xhigh`. Verifier, redo finder,
  redo verifier and second-pass lines keep their models. XEN-LAB.template.md names no model, so it stays as it is.
- Each of the 11 new tests fails on ORIG's code for the reason its change names, while the 24 old tests pass there.
  Each fix also has a mutation of the new code that turns its test red (TESTS.md).
- `finders` and `verifier` give byte-identical output and prompts to ORIG. `lab` differs only in the model on its
  queue line.
- The read-only dry run at 09:48:55 UTC printed `FOLLOWUP XL-043` (XV-049's three needs-lab leads) and
  `labs=1 redo=0 second-pass=0 one-go-not-redone=155`. All 137 files in ledger/ stayed byte-identical, and no lock file
  appeared. XV-001C finished at 09:49:51 UTC, so a scratch run a minute later saw two lab lanes and 158. TESTS.md explains
  every line and number.

## Files

This folder holds CHANGES.md, TESTS.md, PATCH.diff (`diff -ru ORIG ledger`, which applies with `patch -p1`),
test_followups.py (a copy of `tests/test_followups.py`), test_followups.diff (against the first round's test file),
SUMMARY.md and STATUS. The code is in /srv/lanes/xenwave/orchestrator/followups-fix2/ on aws2. The arms and scratch runs
are in /srv/lanes/XEN-FOLLOWUPS-FIX2-20261221/arms/ on aws2.

## Before the live copy is replaced

- Claude Opus 5.5 wrote this code. The standing rule asks for a review by another model family, with corrections and a
  re-review. A lane can't start one, so that review is still owed. PATCH.diff, test_followups.diff and TESTS.md are what
  it needs.
- Deploying means copying `xenwave_prompts.py` over the live one. No template changes, and the loop's command line
  stays.
- After the deploy, `one-go-not-redone` goes from 90 to about 158, and xenwave-onego.tsv from 93 to about 162 rows. Those
  are the one-go ledgers that are recorded only in SPOTCHECK.tsv, now listed (point 5); the wave has no new one-go
  ledgers. A cut-short answer from either host now stops the run with
  `followups: the output from HOST has no END line, so it may be cut short`.
- XV-049 finished at 09:26:20 UTC. If the live loop ran the old code after that, it queued XL-043 for XV-049's leads on
  Claude. At 09:56 UTC, XL-043 and XL-044 had no lane dir on aws2 or aws, so such a line can still be moved to Neon by
  hand, like XL-007 to XL-042. The new code doesn't queue those leads again.

## Not done (follow-ups)

- The backfill of point 4 needs the first verifier's model counts. A second pass with Gemini turns could still get an
  `SS` pass if the state file is lost and the first verifier's transcript is gone as well. The writer flag keeps second
  passes on Claude, so this needs three unlikely events at once.
- The follow-ups of the first round are unchanged: a redo for a ledger_check failure still gets the generic note, and
  briefs/XF44-0162-R.prompt.md still has no queue line.

I didn't run style-check: nothing from this lane is posted or published, and these are internal records, as in the
first round.

## Model record

All 37 assistant messages of this session up to 09:58 UTC ran on one model (anthropic/claude-opus-5-5: 37, reasoning
max), with no refusal fallback. Source: the transcript
`/root/.omo/agent/sessions/--srv-lanes-XEN-FOLLOWUPS-FIX2-20261221--/2026-12-21T09-22-53-204Z_01a297e9-3694-7a49-812c-9856d9c72ecc.jsonl`.

| Step | Model |
|---|---|
| Reading the review, the code, the tests and the live verifier data (read-only) | Claude Opus 5.5 |
| The lab model change and the six fixes in `xenwave_prompts.py` | Claude Opus 5.5 |
| The 11 tests, the ORIG arm and the mutation arms | Claude Opus 5.5 |
| Dry run, scratch run, CHANGES.md, TESTS.md, SUMMARY.md | Claude Opus 5.5 |
| The re-review this answers (REVIEW.md, lane XEN-FOLLOWUPS-REV2-20261221) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh, from that lane's SUMMARY.md) |
| The code it fixes (lane XEN-FOLLOWUPS-FIX-20261221) | Claude Opus 5.5 (from that lane's SUMMARY.md) |

skills loaded: programming (with its testing references), qubes-code-quality 2026-12-21 09:35 UTC (no compaction
since). I didn't load qubes-description-quality or clear-human-communication, because nothing here is posted or
published.
