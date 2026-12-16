# PREJUDGE-20261216-0708-3: pre-judge of six rework items

Judge: Claude Opus 5.5 (anthropic/claude-opus-5-5), 16 Dec 2026, about 07:10-07:30 UTC. I wrote none of the patches or texts and changed none of them. Verdicts are in `JUDGE-QUEUE/verdicts/<id>.json`. The style-check outputs are in `checks/<n>/` in this lane dir.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-core-admin-client-2-PR-547 | hold | The proof page the body links (tracker 135db2a4, `proofs/QubesOS__qubes-core-admin-client__547-rework/README.md` lines 4-7) has a commit list without commit IDs and a stray line `/bin/sh: 1: %h: not found`. Fix: lane RESUBMIT-V3-core-admin-client-2 rewrites the list (ee260aa, 924528c), the orchestrator republishes and repoints the link, then a new pre-judge. Everything else passed. | pr-body 0 FAIL, 2 WARN; commit-msg 0 FAIL, 1 WARN (ee260aa), 0 WARN (924528c); shape 0 FAIL 0 WARN |
| RESUBMIT-V3-core-admin-client-PR-541 | post | One `elif` in the existing reconcile loop replaces the posted second loop (+40 against +64). The councils are clean, with shape ship on c92aa706. The body is the cut text, and its numbers are on the proof page. | pr-body 0 FAIL 0 WARN; commit-msg 0/0 on all three; shape 0 FAIL 0 WARN |
| RESUBMIT-V3-core-admin-client-PR-546 | post | It closes the 0300-directory gap that was shown live, and the test is split from the fix. The councils are clean, with shape ship on d3341bcf. The security grounds come first. | pr-body 0 FAIL, 3 WARN; commit-msg 0/0 on both; shape 0 FAIL 0 WARN |
| RESUBMIT-V3-core-admin-linux-2-PR-255 | post (pr-keep) | The earlier hold is fixed: the proof page at 41496d65 has the per-step model list. The body is the cut text plus the allowed restoration. The code is unchanged and was written by Fable 5.2 (checked in the transcripts). | pr-body 0 FAIL, 1 WARN; no commits to check (no push) |
| RESUBMIT-V3-core-agent-windows-PR-19-revision | post | The earlier hold is fixed: the body prose round now has RESPONSES.md. The commit is new, written by Opus, and smaller. Shape ship on 3c528710 and a five-arm live run. | pr-body 0 FAIL, 1 WARN; commit-msg 0 FAIL 0 WARN; shape 0 FAIL, 1 WARN |
| RESUBMIT-V3-core-qrexec-2-PR-257 | hold | Shape round 3 has no RESPONSES.md. The withdrawal points from plan round 1 were left for an orchestrator decision, and no such decision is recorded. Fix: the orchestrator records keep or withdraw in ORCHESTRATOR-DECISIONS.md; if keep, the lane writes round-3/RESPONSES.md, then a new pre-judge. | pr-body 0 FAIL, 2 WARN; commit-msg 0 FAIL, 1 WARN and 3 WARN; shape 0 FAIL, 2 WARN |

## One sentence per WARN

- 547 pr-body, lead names code: the first sentence names `qvm-remove`, the command the user types, which is the user-visible symptom.
- 547 pr-body, S6 long sentence: it is the one-sentence AI disclosure, which the rules require as one sentence.
- 547 commit-msg ee260aa, `vm:` prefix: the prefix was used on `qubesadmin/vm/__init__.py` before (`vm: ignore QubesVMNotFoundError in DispVMWrapper.cleanup()`), and council round 2 kept it.
- 546 pr-body, lead names code: `qvm-template install` is the command the user runs, and the sentence names the attacker first.
- 546 pr-body, S6 and W12: both are in one sentence inside the Testing and verification spoiler. It reads clearly and is not visible text.
- 255 pr-body, W12: two possessives in one grounds sentence ("the second disk's system", "dom0's LUKS container"). It reads naturally, and the lane kept it after the cut round.
- 19 pr-body, T1 opener "In a Windows qube,": the phrase names where the bug lives, which the kind judgement (in-qube only) depends on.
- 19 shape, size 135 lines: DECISION.md gives the reason (token and SYSTEM check, name lookup, `(null)` refusal, one shared string read replacing two copies, release on refusal paths, Doxygen), and the diff is smaller than the posted one.
- 257 pr-body, lead names code: it names the command and option the user types.
- 257 pr-body, S6 semicolon: "The GUI agent raises the limit; qubes without it keep the default." is clear as one sentence (left by the cut round).
- 257 commit-msg, S11 `--` (4 WARN): the detector reads the option name `--buffer-size` as a dash, so these are false positives.
- 257 shape, same-stmt: `buffer_size = VCHAN_BUFFER_SIZE;` already appears twice in the file, and the retry needs it once more.
- 257 shape, old-tests: existing test helpers gain an optional `preexec_fn` parameter, following `start_client()`'s `stdio` parameter.

## How the checks were done

- Live state: the anonymous API quota was used up at 07:23Z. So the PR heads come from `git ls-remote refs/pull/N/head` and the timeline from each public PR page, read at about 07:24-07:27Z, plus the snapshot of 06:16Z. Every head equals the expected head. No person commented or reviewed after the snapshot. The "Closed" badge on the #541 page belongs to the cross-referenced #542.
- Bundles: every bundle was fetched into a fresh clone of upstream. Head, tree, parent, author/committer and the absence of trailers were checked, and the diffs read. For 547 and 541, I ran the new unit tests myself on each commit and with the fix reverted. 546 needs the CI image (the local Python lacks the `rpm` module), so for it I relied on the published unit-arm and CI logs.
- Transcripts, model of every assistant message: RESUBMIT-V3-core-admin-client-2 279/279, RESUBMIT-V3-core-admin-client 234/234, RESUBMIT-V3-core-admin-linux-2 124/124, RESUBMIT-V3-core-agent-windows 400/400 (attempts 1-3 and out.jsonl) and RESUBMIT-V3-core-qrexec-2 358/358, all claude-opus-5-5. REV-255-FABLE: all 33 tool calls that wrote the two dracut files are claude-fable-5-2; its one gemini-4-neon message and nine gpt-6.3-astra messages only ran read-only checks or wrote a STATUS file. Prose writers per MODEL.txt: claude-fable-5-1 (547, 541, 546, 255, 257) and claude-opus-5-5 (19). lanes4 is unreachable, but no item depends on a lanes4 transcript.
- Bodies: each body was compared word for word with its last prose round's cut text. The only differences are the filled proof link and the changes named in RESPONSES.md.
- Duplicates: `tracker/docs/submissions.md` (04:57Z) and the snapshot index.

## Models used for each step of this lane

| Step | Model |
|---|---|
| reading records, bundle and tree checks, unit-test runs, style-check runs, transcript model counts | Claude Opus 5.5 (this session) |
| judgement, verdicts and this summary | Claude Opus 5.5 (this session) |

No refusal fallback answered any part of this session, and I ran no council round.
