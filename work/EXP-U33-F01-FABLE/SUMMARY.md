# EXP-U33-F01-FABLE: internal handoff, 2026-12-15 UTC

An approved writer is needed. Claude Opus 5.5 declined the turn, and
the fallback model cannot revise the public texts under the lane rules.
No council process for this lane was running on either host at the check.
Neither draft has cleared review. Nothing was queued in this handoff.

| Draft | Valid reviews | Blocking points | Result |
| --- | ---: | ---: | --- |
| Mail, round 4 | 1 | 1 | Incomplete |
| Issue, round 2 | 3 | 8 | Blocked |

The current decisions are in `../COUNCIL/EXP-U33-F01/round-4/SUMMARY.md`
and `../COUNCIL/EXP-U33-F01-issue/round-2/SUMMARY.md`. The mail needs
to distinguish which test ran with Driver Verifier enabled. The issue
has unresolved comments about test setup, evidence and the scope of
the claims. The proof pages still need reconciliation.

The council records name Claude Opus 5.5 as author of both reviewed
drafts. Gemini 4 Neon returned the only valid mail review. GPT 6.3
Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the issue.
`openai/gpt-6.3-astra` checked the records and process state and wrote
this internal handoff and STATUS. It did not edit the drafts, rerun
tests or start another review.

## Earlier handoff, 2026-12-14 UTC

The following results and machine states are historical.

The jobs finished. The mail and issue are still drafts. Neither cleared
review, so this handoff does not release either item for submission.

## Review results

| Item | Valid reviews | Blocking points | Result |
| --- | ---: | ---: | --- |
| Plan, round 1 | 3 | 7 | Blocked |
| Mail, round 2 | 3 | 10 | Blocked |
| Issue, round 1 | 1 | 3 | Incomplete |

The issue review ended with `COUNCIL_ISSUE_R1_EXIT=3`. The shell's exit
code of 0 was for the final log display. The other three reviewers did
not return valid reviews. No review job for this lane was still running.

The round summaries are under `../COUNCIL/EXP-U33-F01/round-{1,2}/`
and `../COUNCIL/EXP-U33-F01-issue/round-1/`. Use those summaries:
the two corresponding output logs in `work/out/` on AWS were copied
before the mail and issue reviews finished. The mail and issue drafts
in `work/out/mail.txt` and `work/out/issue.final.md` match the reviewed
inputs by SHA-256. The draft title is in `work/out/issue-title.txt`.
Both README drafts under `work/proof/` differ from the working copies
on the writer host. No new queue entry was created in this handoff.

## Build and lab status

All four builds finished with zero warnings and errors (`build/run_build.log`).
The main bare-metal run finished at 19:31:40 UTC. Its logs distinguish
the stock driver 9.1.0.0 from the reference build 9.1.0.301. The reference
build ran on the Windows guest. Both online resize jobs returned 0.

The Driver Verifier comparison is inconclusive. Two earlier steps returned
1. The later stock and reference jobs both returned 0, but both logs
recorded 9.1.0.301 with the same SHA-256. They do not establish a stock
baseline under Verifier.

The lab log recorded `MATRIX3_DONE` at 23:12:28 UTC. `verifier-off.log`
recorded zero flags and `swap-revert.log` confirmed the signed stock
driver 9.1.0.0 after the swap. At the direct check the Windows guest was
running, KSM was off, and no matching runner or lock holder remained.
No build process or open build disk was found on AWS.

Boot IDs for the checks:

- AWS lane: `4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725`
- Test host: `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`
- Writer host: `e8ad5338-df7d-4ce8-b79d-67546ebeb636`

## Model record

- Both drafts credit Gemini 4 Carbon and Gemini 4 Neon with the original
  finding, and Claude Opus 5.5 and Gemini 4 Neon with earlier verification.
  Those steps predate this lane.
- `anthropic/claude-fable-5-2` prepared the reference change and build
  scripts. `ai-gateway-anthropic/claude-fable-5-2` ran the builds and lab
  jobs, wrote the plan, mail, issue and README drafts, and ran the reviews.
- `anthropic/claude-opus-5-5` helped with lab setup and notes.
  `ai-gateway-anthropic/claude-opus-5-5` also appeared during fallback.
  `openai/gpt-6.3-astra` checked job status, reconciled the records and
  wrote this handoff and `STATUS`.
- Valid plan reviews: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5.
  Valid mail reviews: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.
  The only valid issue review was GPT 6.3 Astra.
