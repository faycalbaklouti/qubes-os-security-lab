# POSTJUDGE-20261216-0342-3: verdicts on six qubes-issues body edits

Verdicts are in JUDGE-QUEUE/verdicts/<id>.json. Style-check output is in style/<issue>.txt here. Nothing was posted, and nothing under claimed/, held/ or done/ was touched.

| item | decision | reason | style-check (--kind issue, exact bytes and title) |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11368 | post | Every check passes: the body is the round-2 cut text plus the one restoration RESPONSES.md records and the new proof permalink; all claims are on the proof page; the live issue is unchanged since the snapshot and has no comments. | result: 0 failures, 0 warnings |
| RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11372 | hold | Hold: the body is accurate and passes style, grounds and claims, but the council record has no RESPONSES.md for round 1 or 2, so the round-2 restorations are not answered in the record. Lane RESUBMIT-V3-ISSUES-qi-3 should add RESPONSES.md to each round (or re-run one round on this exact body) and requeue it unchanged. | result: 0 failures, 0 warnings |
| RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11392 | hold | Hold: the body says the fix "rejects tips without a signature from a key in maintainers.asc", but install.sh imports maintainers.asc from the same clone the attacker controls (install.sh line 119), and PR #102's own Caveat and SEC-KIND-XFAM require saying the printed key still has to be compared; also the new title was in no council round, no round has RESPONSES.md, and no second model family confirmed the finding (verification Claude Opus 5.5 only). Lane RESUBMIT-V3-ISSUES-qi-3 should restore the caveat from FACTS/PR #102, run one round on the exact title and body with RESPONSES.md, and get a cross-family (non-Claude) confirmation of the finding before requeueing. | result: 0 failures, 0 warnings |
| RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404 | hold | Hold: the body is accurate and passes, but the new title (title.txt) was in no council round, and no round has RESPONSES.md. Lane RESUBMIT-V3-ISSUES-qi-3 should run one round on the exact title and body, write RESPONSES.md, and requeue unchanged or as revised. | result: 0 failures, 1 warnings |
| RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11406 | hold | Hold: the body is accurate and stays off the firmware point marmarek made, but the new title (title.txt) was in no council round, round 1 ended incomplete and no round has RESPONSES.md (the lead rewrite between rounds 2 and 3 is unrecorded). Lane RESUBMIT-V3-ISSUES-qi-3 should run one round on the exact title and body, write RESPONSES.md, and requeue. | result: 0 failures, 1 warnings |
| RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11407 | hold | Hold: the body is accurate and passes style, grounds and claims, but the round-1 council record has no RESPONSES.md, so the edits after the cut ("Separately," changed to "In another run,") are not answered in the record. Lane RESUBMIT-V3-ISSUES-qi-3 should add RESPONSES.md (or re-run one round on this exact body) and requeue it unchanged. | result: 0 failures, 1 warnings |

## WARNs (one sentence each)

- 11404 W11, line 14: the step names the package and URL a maintainer must paste, so the identifiers are justified.
- 11406 W11, line 41: the sentence names the two boot options that still work, which is the behaviour change itself.
- 11407 lead: the first sentence names `qvm-block attach ... dom0:mmcblk0` because that attach is the precondition of the grounds.

## Common finding for the qi-3 items

The RESUBMIT-V3-ISSUES-qi-3 lane's council rounds have SUMMARY.md but no RESPONSES.md in any round. The edits made after the cuts are written down only in the item notes and the lane SUMMARY.md. The lane also changed three titles (11392, 11404, 11406) that were not part of any round, because council.py's cut and reader prompts only receive body.md. Earlier judges held the qi-1, qi-4 and qi-5 items on the same title gap. Item 11392 also has a substantive problem. Its body says the fix "rejects tips without a signature from a key in maintainers.asc". But install.sh line 119 imports maintainers.asc from the attacker-controlled clone, so the PR #102 Caveat and SEC-KIND-XFAM require the text to say the printed key still has to be compared. Its finding was also verified only by Claude (Opus 5.5 in both TR-issues and SEC-KIND-XFAM).

## Steps and models (from transcripts)

| step | model |
|---|---|
| this judgement (all checks, verdicts, this summary) | claude-opus-5-5. Own transcript: anthropic/claude-opus-5-5 at first; the last turns ran on ai-gateway-anthropic/claude-opus-5-5 after a provider retry (same Claude model) |
| bodies (prose_writer.py) | claude-opus-5-5 for all six (writer logs) |
| lane work RESUBMIT-V3-ISSUES-qi-2 / qi-3 | only claude-opus-5-5 (anthropic and ai-gateway-anthropic routes) in out.jsonl and attempt-1/out.jsonl on aws2 |
| council cuts and reader | openai/gpt-6.3-astra (11406 round 1: GPT, Gemini 4 Neon and Gemini 4 Carbon all failed, no text) |
| finding / verification | from RESUBMIT-ATTRIB/attribution.json, as listed on each proof page (11368 finding unknown, verification Gemini 4 Carbon plus a bare-metal run by Fable 5.2 and Opus 5.5; 11392 verification Opus 5.5 only) |

No council.py round was re-run by this judge. Anonymous GitHub quota: one live read of #11368 (issue and timeline, 03:57Z); the held items used the 03:03:15Z snapshot.
