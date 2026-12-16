# RESUBMIT-V3-ISSUES-qi-7: five issue bodies brought to the 15/16 Dec standard

Four of the five issues have a new body in the judge queue. #11379 has none because the bug is gone from upstream. #11382 was held after round 3 and queued after the round 4 the orchestrator granted. This lane posted, edited and commented nothing.

| Issue | Written or skipped, and why | Council result | Queue item |
|---|---|---|---|
| [QubesOS/qubes-issues#11376](https://github.com/QubesOS/qubes-issues/issues/11376) `[bug:mid]` | Written; **title changed** to the symptom: "A net qube keeps sending DNS queries from an open socket to the old server after a DNS change [bug:mid]". Short body pointing to the open fix QubesOS/qubes-core-agent-linux#711, with one fold of the decisive rule and conntrack lines from the 15 Dec run of the steps. Publishes `proof-for-publish/QubesOS__qubes-issues__11376-steps-20261215/`. | round 1 plan (GPT 6.3 Astra, 2 blocking, answered); round 2 prose blocking only on the title reader (answered, rejected per D3.3); round 3 clean | `RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11376.json` |
| [QubesOS/qubes-issues#11378](https://github.com/QubesOS/qubes-issues/issues/11378) `[bug:mid]` | Written; **title changed** to the symptom: "qrexec refuses calls after a qube registers an argument for a service name containing '+' [bug:mid]". The file-mode part is left to the PR (the council called it a second defect). Points to the open fix QubesOS/qubes-core-qrexec#262. Publishes `proof-for-publish/QubesOS__qubes-issues__11378-steps-20261214/`. | round 1 plan (2 blocking, answered); round 2 blocking only on the title reader (answered); round 3 clean | `RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11378.json` |
| [QubesOS/qubes-issues#11379](https://github.com/QubesOS/qubes-issues/issues/11379) `[bug:mid]` | **Skipped: fixed upstream another way.** marmarek's 9d4e53d7 (15 Dec) reverts fbe494a2, the commit that caused the bug, on qubes-app-linux-usb-proxy main. A new body would describe a bug that no branch has. The orchestrator should decide about a short comment on #11379 and about our PR #65 (`ISSUE-qubes-issues-11379/SKIPPED.md`). | none | none |
| [QubesOS/qubes-issues#11382](https://github.com/QubesOS/qubes-issues/issues/11382) `[bug:mid]` | Written; **title changed** to the symptom: "Anti Evil Maid mounts its USB stick over /usr/lib when the label is aem/../../../lib [bug:mid]". Short body pointing to the open fix QubesOS/qubes-antievilmaid#49, with one fold of the decisive lines from the stock boot. It links the already published proof at tracker commit 18892213 (no PROOF_URL). Held after round 3 (`HELD.round3.md`). Round 4 ran on the round-3 cut byte for byte, and the body is its cut text with no restorations. | round 1 plan clean; round 2 blocking on the title reader (answered); round 3 blocking (2 points, about the fix PR); round 4 `--kind issue` clean (GPT 6.3 Astra) | `RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382.json` |
| [QubesOS/qubes-issues#11383](https://github.com/QubesOS/qubes-issues/issues/11383) `[bug:mid]` | Written; title unchanged. The "Split on 12 Dec" note is removed, and the body names it as the verify-only case of #3498. Points to the open fix QubesOS/qubes-core-admin-client#545. Publishes `proof-for-publish/QubesOS__qubes-issues__11383-steps-20261214/` (new: `tar-delete.txt`, which backs the reason step 3 uses a script). | round 1 plan clean; round 2 clean | `RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11383.json` |

## What the judge needs to know

- Each queued body is the last clean round's cut text, with only the changes listed in that round's RESPONSES.md under `COUNCIL/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-<n>/round-<r>/`. Those changes are sentences the reader skimmed (deleted), two places where a cut had changed a fact (#11376: an untested NetworkManager claim and a fold label), and one sentence marked as an inference (#11376, new sockets). `planned_body_sha256` in each item matches body.md on the lab host (checked). `current_body_sha256` is the live body at snapshot 2026-12-16T03:03Z; none of the five issues has changed since 12 Dec.
- None of the five issues has comments, and the five fix PRs have no maintainer review. No text is quoted anywhere, so nothing had to be kept word for word.
- All three queued bodies hold `PROOF_URL` once. Publish the matching proof-for-publish folder first. Each README was written by Claude Opus 5.5 and passed the style check with 0 failures and 0 warnings. Every file was checked with `git check-ignore` and only the `!proofs/**/*.log` allow rule matched. The run files come from the earlier reworks RESUBMIT-ISSUES-qi-4 and qi-5, which never published them; their logs use role names and no lab names.
- Round 2 on #11376, #11378 and #11382 blocked only on the title reader ("what the change does: not stated"). That point was rejected because an issue title never states the fix (D3.3). Round 3 then ran on body.md, with title.txt passed as `--context`.
- Kind: no change proposed. SEC-KIND-XFAM keeps #11376 and #11382 as bug ("needs evidence"), and its spot-check keeps #11383 as bug. Do not apply the old SEC-KIND-SWEEP retitles for #11376 and #11382. For the kind record: #3498, which the #11383 body names as the general case, carries the maintainers' `security` and `P: major` labels (read 16 Dec). The #11383 item notes ask the orchestrator whether the kind judge should look at the pair.
- Follow-ups for the PR lanes, not folded into the issues: the reader asked for #545 to handle selected qubes and excluded volumes; #262 still carries the file-mode change that the #11378 issue no longer mentions; #711 has a held pr-revision (RESUBMIT-CODE-core-agent-linux-w2b-711).

## Style check (`style-check --kind issue --repo QubesOS/qubes-issues --title <title> body.md`)

| Issue | Result | WARN answered |
|---|---|---|
| #11376 | 0 failures, 0 warnings | - |
| #11378 | 0 failures, 1 warning | `lead`: sentence 1 contains `+` in backticks. That is the character the bug turns on, not a code identifier, and the council's round-3 cut put it back after I spelled it out. |
| #11383 | 0 failures, 1 warning | `lead`: sentence 1 names `qvm-backup-restore --verify-only`. That command is what the user runs and meets, it is already in the title, and the council kept it in all rounds. |
| #11382 | 0 failures, 1 warning | `lead`: sentence 1 names the label `aem/../../../lib` in backticks. The label is what triggers the bug, and the reader must type it in step 3. The round-3 S6 warning is gone after the round-4 cut. |
| proof READMEs (3) | 0 failures, 0 warnings | - |

Outputs: `ISSUE-qubes-issues-<n>/style-check.txt` and `proof-readme-style-check.txt`.

## Model record

| Step | Model |
|---|---|
| Earlier steps (finding, verification, review) | from `RESUBMIT-ATTRIB/attribution.json`, copied into each item's `models` field (`unknown` where it says so). The step-run models come from the earlier lanes' proof READMEs and RESPONSES: #11378 Claude Fable 5.2 and Claude Opus 5.5, #11383 Claude Fable 5.2, #11376 Claude Opus 5.5. |
| PLAN.md, FACTS.md, RESPONSES.md, proof READMEs, tar --delete check, edits after the writer, queue items, this summary | Claude Opus 5.5 (this lane; the Fable gate picked Opus) |
| Bodies of #11376, #11378, #11382, #11383 | Claude Opus 5.5 through `prose_writer.py` (clean context, FACTS and three examples) |
| Council critics | GPT 6.3 Astra (round 1 plans; round 2 cut and reader; round 3 on #11376 and #11378); Gemini 4 Neon (ai-gateway) for round 3 on #11382; GPT 6.3 Astra for round 4 on #11382 (cut and reader, body and title) |
| Kind judgement | SEC-KIND-XFAM (Claude Opus 5.5); no new judgement in this lane |

The writer examples were QubesOS/qubes-issues#11298, #11250 and #10819. Other people filed them with the Markdown template, and maintainers answered them.

## Round 4 for #11382 (resume, 16 Dec)

The input was `body.round3-cut.md` byte for byte, because round 3 recorded no restorations. The round-3 input is kept as `body.round3-input.md`. The result was clean, with 5 wording cuts, all accepted. The reader notes about the fix (which labels stay valid, a real Qubes boot) were left to #49 and the untested-scope sentence (`COUNCIL/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382/round-4/RESPONSES.md`). The issue has no comments, so nothing was quoted. Steps of this resume: round-4 input, RESPONSES.md, claim check, queue item and this update by Claude Opus 5.5. The critic was GPT 6.3 Astra.
