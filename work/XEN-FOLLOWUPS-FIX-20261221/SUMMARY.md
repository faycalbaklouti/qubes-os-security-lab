# XEN-FOLLOWUPS-FIX-20261221: summary

I fixed the 14 points of the Gemini 4 Neon review (REVIEW.md) in the sandbox copy of the Xen wave's follow-up step
(`xenwave_prompts.py followups`) and its two lane templates. I also added the test-only host and path overrides and
`--dry-run`, wrote 24 hermetic tests, and did one real read-only dry run. I wrote only in the sandbox, my lane scratch on
aws2 and this folder. No lane was started, stopped or resumed, and nothing was posted.

## Results

- All 24 tests pass on the fixed copy (3.4 s). Against ORIG's logic, run with only the plumbing the tests need, 21 of
  them fail. With the review's literal one-go and STATUS rules, the two tests that guard those rules fail (TESTS.md).
- The dry run against aws queues XF44-0319-R and XV-R05. Both come from XV-042, which wrote its STATUS at 08:23:57 UTC,
  after the sandbox copy. The sandbox queues hold neither. The summary was
  `labs=0 redo=2 second-pass=0 one-go-not-redone=90`, and the sandbox ledger stayed unchanged.
- The command lines and function names stay. `finders`, `verifier` and `lab` give byte-identical output to ORIG with
  the same templates.
- I changed the review's proposal where it would misfire: the one-go rule (point 4), the STATUS awk (point 7) and the
  `shuf` resample (point 12). In point 7 I also kept the VERIFY.md check and the needs-lab pattern a little looser.
  Point 6 was already fixed; I kept it and extended it to second redos. I added `XENWAVE_LANES` for the transcript root.
  CHANGES.md says why for each.

## Files

This folder holds CHANGES.md, TESTS.md, PATCH.diff (`diff -ru ORIG ledger`), test_followups.py (a copy of
`tests/test_followups.py`), SUMMARY.md and STATUS. The code is in /srv/lanes/xenwave/orchestrator/followups-fix/ on aws2,
in `ledger/` and `tests/`. The scratch arms that show the tests failing are in /srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/
on aws2.

## Before the live copy is replaced

- Claude Opus 5.5 wrote this code. The standing rule asks for a review by another model family, with corrections and a
  re-review. A lane can't start one, so that review is still owed. PATCH.diff and TESTS.md are what it needs.
- Deploying means copying the three changed files over the live ones; the loop's command line stays. The log will show
  `FOLLOWUP-WAIT` and `FOLLOWUP-WARNING` lines, the summary's new `second-pass=` field, and a one-line error instead of a
  traceback when a remote script fails. A lock file appears next to xenwave.queue.
- The old code classifies XV-042's `mbi2_reloc` row the same way. So if the live loop already queued XF44-0319-R and
  XV-R05, the new code queues nothing for it.

## Not done (follow-ups)

- With the CC template, a one-go ledger whose sampled rows hold up goes only into SPOTCHECK.tsv. xenwave-onego.tsv will
  then list only the one-go ledgers that verifiers still put into REDO.tsv (every one so far, through XV-043). If the list
  should stay complete, followups would also need to read SPOTCHECK.tsv.
- A redo for a ledger_check failure gets the generic note "marked these functions clean although they are not:
  (whole ledger)". The note could quote the REDO reason instead.
- briefs/XF44-0162-R.prompt.md has no queue line and no lane dir on aws or aws2, and its chunk is one-go only, so
  followups never queues it. It looks like a leftover. The review called it "already queued"; it isn't in the sandbox
  queue.

No style-check WARNs to answer: nothing from this lane is posted or published, so I didn't run the checker on these
internal records.

## Model record

All 38 assistant messages of this session up to 09:04 UTC ran on one model (anthropic/claude-opus-5-5: 38), with no refusal fallback.
Source: the transcript `/root/.omo/agent/sessions/--srv-lanes-XEN-FOLLOWUPS-FIX-20261221--/2026-12-21T08-23-11-688Z_01a297b2-9048-7d85-b9a8-89e94aa0c7bc.jsonl`.

| Step | Model |
|---|---|
| Reading the review, the code, the templates and the real verifier data (read-only) | Claude Opus 5.5 |
| Fix code in `xenwave_prompts.py` and the two template edits | Claude Opus 5.5 |
| Tests (`test_followups.py`) and the scratch arms | Claude Opus 5.5 |
| Dry run, comparisons, TESTS.md, CHANGES.md, SUMMARY.md | Claude Opus 5.5 |
| The review this answers (REVIEW.md, lane XEN-FOLLOWUPS-REV-20261221) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, from that lane's SUMMARY.md) |
| The original follow-up code | Claude Opus 5.5 (orchestrator session, from the brief) |

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, programming 2026-12-21 08:25 UTC
(no compaction since)
