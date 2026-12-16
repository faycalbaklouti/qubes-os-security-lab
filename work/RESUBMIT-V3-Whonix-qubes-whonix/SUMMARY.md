# RESUBMIT-V3-Whonix-qubes-whonix: SUMMARY

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-16T05:19Z. guide read: qubes-whonix has no repository guide under references/repos/ (none on the lab host either); followed the code skill's general rules and the file's own style. Writer model: Claude Opus 5.5 (anthropic/claude-opus-5-5, PI_MODEL=claude-opus-5-5), every assistant message of this lane; no refusal fallback answered.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [Whonix/qubes-whonix#11](https://github.com/Whonix/qubes-whonix/pull/11) `[bug:low]` | rewrite (old patch by Kimi K3.1 Pro; 46-line hand-written path walker) | 1 fix commit `cf4342e7`, tree `6efcc31f`; no test commit (repo has no tests; CI is bandit and CodeQL) | 1 file, 46+/4- before; 40+/2- after | pylint 10.00/10 and bandit unchanged (25 Low) on master and branch; container edge cases: master 3/9 and revert 3/9, branch 11/11; live Qubes OS 4.3.2 boots: master and revert rewrite the root file and hang, branch refuses both and finishes, normal-use files still updated | `proof-for-publish/Whonix__qubes-whonix__11-v3/` (README.md, logs/, scripts/) | `JUDGE-QUEUE/items/RESUBMIT-V3-Whonix-qubes-whonix-PR-11.json` (kind `pr-revision`) |

## Duplicate check
Our records: docs/submissions.md lists #11 (PR) and #10 (issue); JUDGE-QUEUE has the done body edit L5b-qubes-whonix-11-body and the resolved sec-kind items (keep `[bug:low]`). No other PR covers #10. This is a rework of our own open PR, not a new submission.

## Councils (all records in COUNCIL/ on the lab host, RESPONSES.md in every round)
- RESUBMIT-V3-Whonix-qubes-whonix-PR-11: round 1 plan (blocking 4, answered, plan revised), rounds 2 and 3 patch (blocking 2, then 1). Round 3's only blocking point was the unfinished live run; it was completed before queueing and went to the shape round as context. Round 3 was the cap; no fourth round was run on this ID.
- RESUBMIT-V3-Whonix-qubes-whonix-PR-11-shape: round 1 shape on tree `6efcc31fecac4e21c7bf01bad19945a2970cfa6e`, verdict `ship`, 0 blocking. Its one fact correction (revert-arm service state) was applied to the proof README and FACTS.md (no code change).
- RESUBMIT-V3-Whonix-qubes-whonix-PR-11-body: round 1 prose (cut-only plus reader), clean. After the pre-judge hold (16 Dec 08:19Z): round 2 plan (3 blocking, all accepted: two-sentence lead without code names, one plain fold per run, the Whonix example evidence corrected), round 3 prose with body and title, clean, the last round of this ID. body.md = round-3/cut-body2.md with the changes in round-3/RESPONSES.md (one cut reverted to word order because it brought back the T1 framing opener, whitespace, proof permalink). Title unchanged and checked in round 3, so no title file.
Every critic was openai/gpt-6.3-astra (another family than the author).

## Model record (for the item's `models` field)
- finding: unknown (RESUBMIT-ATTRIB after DEEP-ATTRIB).
- verification: earlier proof by Gemini 4 Carbon (lane L5b); this revision by Claude Opus 5.5 (builds, container harness, live boots).
- code: Claude Opus 5.5, this lane, every changed line; replaces the Kimi K3.1 Pro patch.
- review: earlier unknown (JQ-L5b); plan, patch, shape and prose rounds: openai/gpt-6.3-astra.
- text: body by Claude Opus 5.5 through prose_writer.py (written again after the hold), cut by openai/gpt-6.3-astra in body round 3; disclosure, commit message, proof README by Claude Opus 5.5 (this lane).
- kind judgement: Claude Opus 5.5, SEC-KIND-XFAM (14 Dec): keep `[bug:low]`.

## Style-check results and answers to the WARNs
- Commit message: 0 failures, 0 warnings.
- Shape check (`--kind shape --git`): 0 failures, 1 WARN: 42 changed non-test lines, above 30. Reason: the checks must run on the opened descriptor (a path check can be raced by the user), truncation must move after the check, and the descriptor must be closed on every failure; the old head was 50 lines.
- body.md (`--kind pr-body`, after the hold): 0 failures, 0 warnings. Sentence 1 is now "An unprivileged Whonix-Workstation user can make root rewrite matching IP addresses in a root-owned file at boot.", and the disclosure sentence has no semicolon (the only semicolons are inside quoted shell commands in the folds).
- Proof README (`--kind issue`): 0 failures, 7 WARNs, all identifier density, long sentences or a code-first lead in sentences that quote exact values, file names and commands, which a proof page has to show.

## Notes for the judge
- Push only tree `6efcc31f`; head seen `b392e8c9`. Replace PROOF_URL with the proof README permalink.
- The organisation's PR template has a legal "Mandatory Checklist" box. The current body has none, and this lane doesn't tick a legal box for the account holder.
- Live runs used throwaway qubes on the shared lab dom0 (`ssh dom0`); both were removed, and /root/e2e/RV3QW11 was deleted. The first master attempt failed before any test step (qrexec start timeout on the busy host); it is kept as `PR-11/e2e/base-failed-qrexec-timeout.log` and is not part of the results.
- Tracker note, not for submission: `PR-11/TRACKER-NOTE-non-utf8-truncation.md` (master empties a non-UTF-8 file it tries to rewrite; affects system files too; non-security, no user report).

## Hold answered (16 Dec 09:16Z)
The pre-judge held only the body (lead and disclosure semicolon). Code, commit cf4342e7, tree 6efcc31f, bundle and push.md are unchanged. New body: PR-11/body.md (sha256 ea7458b7...). Queue item updated in place (models.review and models.text extended, notes record the hold answer). Writer model of this pass: Claude Opus 5.5 (claude-opus-5-5); critic: openai/gpt-6.3-astra.
