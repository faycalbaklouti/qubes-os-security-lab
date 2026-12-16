# RESUBMIT-V3-anaconda-addon: lane notes

Task: bring QubesOS/qubes-anaconda-addon#30 up to the 15 Dec standards as its code author.

## Host and model

- Lane host: aws2 (hostname qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, 16 vCPU). Lab host: `ssh aws` (boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725).
- Model: anthropic/claude-opus-5-5 (PI_PROVIDER=anthropic, PI_MODEL=claude-opus-5-5, session 01a27c8a-3323-7218-93f0-7f5d630e613f, started 2026-12-16T01:49:21Z). The writer gate moved the lane from Claude Fable 5.2 to Claude Opus 5.5 (`family.note`: "Fable unavailable at start (state=up writer=anthropic/claude-opus-5-5)"). No refusal fallback and no compaction happened in this session up to the time of each entry below.

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council qubes-maintainer-review 2026-12-16T01:51:13Z
guide read: qubes-anaconda-addon (references/repos/qubes-anaconda-addon.md) 2026-12-16T01:51:13Z
also read: lane rules REVIEW-RULES.md, CLARITY-RULES.md, PROOF-RULES.md; JUDGE-QUEUE/README.md; DUP-999-ROOTCAUSE/INSTRUCTIONS.md; OPS-RESUBMIT-APPLY/README.md and the tracker's resubmit_apply.py disclosure checks; publish_proof.py; /srv/lanes/WRITER-CARD.md; council.py and prose_writer.py.

## Earlier work reused

- Held item RESUBMIT-CODE-anaconda-addon-30 (15 Dec, lane RESUBMIT-CODE-anaconda-addon): its keep decision, owner note, duplication counts, CI record and merge checks. Each fact was checked again today on the branch (DECISION.md, "State read on 16 Dec"). Its shape round (COUNCIL/RESUBMIT-CODE-anaconda-addon-30/round-1, 15 Dec, same tree) is a review of the same bytes and is listed on the proof page; this lane ran its own shape round under the new item ID.
- Lane RESUBMIT-PROSE-anaconda-addon (15 Dec): a 55 KB body with full logs in its folds and a `Models used:` line, cleared in its round 4 but never queued. Not reused: the 15 Dec rules ("Decisive lines only", one-sentence disclosure, writer card) replace that form. Its checks of the code claims were read and agree with this lane's own reading.
- End-to-end proof at tracker `608db4e1` (12 Dec): still holds for this tree (DECISION.md, "Proof that still holds"). No lab, VM or qube was started by this lane.

## Duplicate check (02:15 UTC)

- docs/submissions.md: one row for this repository, QubesOS/qubes-anaconda-addon#30 (sec:mid).
- JUDGE-QUEUE: R2-anaconda-addon-30-reply (done 12 Dec), RESUBMIT-CODE-anaconda-addon-30 (held 16 Dec 00:01, superseded by this item), RESUBMIT-ISSUES-qi-8-qubes-issues-11408 (held) and RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11408 (an issue-edit of the companion issue, a separate target, same tag `[sec:mid]`, links this PR as the fix). No other item for the PR body or code of #30.

## State checks (no GitHub API call)

- `git ls-remote` (01:55 UTC): `main` d19b7de1a14db30e59918a16077499faa7c2bb16, refs/pull/30/head 10761f1d38a72fb4e28b0c4fc748de4ecdbb5215. Tree 51f5b22529273bfb2925b467ab387565e5f9703c.
- GitHub snapshot taken 2026-12-16T00:55:17Z: PR open, mergeable, no issue comments, one review thread by ryrona2 closed with "Okay." (review submitted 2026-12-13T09:30:07Z). No labels.
- GitLab API: pipeline 3190551200 (ref pr-30, merge commit 52cb49a8) success; jobs r4.3:prep:sources, r4.3:build:host-fc41, r4.3:install:host-fc41, r4.3:repro:host-fc41 all success.
- `python3 -m py_compile` on every .py file at the head: clean (Python 3.12.3).
- `git merge-tree --write-tree`: #30 merges cleanly with #27, #28 and #29.
- sha256 of gui/spokes/qubes_os.py: PR head b47816b7... (= patched RPM in the proof), main 7935a4e0... (= ISO and stock rebuild). No other file differs between main and the head.

## Code rules

- Duplication counts (C3.7): `self.qubes_data.allow_usb_keyboard =` 0 places on base, 1 on head; `choice_allow_usb_keyboard.get_selected()` 0 on base, 1 on head; `self.qubes_data.allow_usb_mouse =` 1 and 1.
- Review triage (C3.8): the shape round raised no finding to change; shortstat 1 file changed, 3 insertions(+) before and after.
- Tests (C4.7): the repository has no test suite or fixtures, so there is no test commit to split; the single commit passes CI on its own.
- style-check --kind commit-msg: 0 failures, 0 warnings (logs/style-commit-msg.txt). style-check --kind shape: 0 failures, 0 warnings, tree 51f5b225 (logs/style-shape.txt).

## Shape round

COUNCIL/RESUBMIT-V3-anaconda-addon-PR-30/round-1 (02:06-02:07 UTC): GPT 6.3 Astra (actual gpt-6.3-astra), ship, 0 blocking points; RESULT clean. RESPONSES.md and TREE.txt written and copied to the lab host (sha256 of RESPONSES.md the same on both).

## Finding attribution

RESUBMIT-ATTRIB names no finder for #30. The finding is DOM0-REM-01 in `verification/adversarial-review/02-gemini-carbon-remaining-dom0-code.md`, first published on 30 Nov in tracker commit ac8aa9f5 ("publish 6-lane multi-model adversarial review suite"). Its first-pass text has the exact missing statement as "Minimal Fix Guidance". The file name names the lane's configured model (Gemini 4 Carbon); its header doesn't, and no transcript record for it is at hand. So the proof page says "a source-audit lane configured for Gemini 4 Carbon, whose answering model no record names". The submitted code is Claude's: Opus 5.5 committed it on 12 Dec, and Fable 5.2 wrote it again from main on 14 Dec with the same bytes, which also meets the rule that code a Gemini model wrote first gets a Fable or Opus rewrite.

## Proof page

`publish_proof.py` deletes `proofs/<name>/` before copying. The lane dir's `proof-for-publish/QubesOS__qubes-anaconda-addon__usb-keyboard/` is a byte-exact copy of the published folder (43 files, sha256 lists equal), and only README.md is replaced. The new README keeps every hash, version, command and trace line of the 12 Dec page. It drops the cloud provider name and the host kernel version (checker FAIL `internal`), replaces the internal kickstart disk label with `...`, states KSM next to "The test makes no timing or memory claims", links the screenshots and logs, adds the 16 Dec re-check and the CI pipeline, and ends with the `Models used:` line and the disclosure sentence. style-check --kind issue on the old README: 5 failures, 40 warnings; on the new one: 0 failures, 3 warnings (all on the `Models used:` line).

## Comment-checker hook

The hook fired on files this lane copied for reading or as review context: the 15 Dec harness, the old council's and this council's `head-*.py` inputs (verbatim `git show` of upstream files), the lab's publish and apply tools, and the published proof scripts. Each comment was already in its file; none of these files was edited.

## Prose step

- Writer run 1 (02:13-02:43 UTC): the writer's model session hung; `prose_writer.py` stopped it at its 1800 s limit (TimeoutExpired), no text. Other lanes' writers finished normally in that window, so this was a one-off stall.
- Writer run 2 (02:44-02:56 UTC): text in `PR-30/body-writer-1.md` (420 words, `MODEL.txt` claude-opus-5-5). A watchdog in this lane stopped the writer session after 12 minutes; the script had its final message already and took no retry. Not used: the lead said a compromised sys-usb "can type into dom0" (not shown), and the testing fold had six sentences.
- Writer run 3 (02:57-03:10 UTC), with `--task` (`PR-30/writer-task.txt`): text in `PR-30/body-writer.md` (505 words, `MODEL.txt` claude-opus-5-5). Used.
- Examples given to the writer: #26 (ben-grande), #25 (marmarek), #23 (ben-grande), the three newest merged maintainer PRs of this repository with a body of more than two words (STYLE-DATA-20261214/prs/qubes-anaconda-addon.jsonl).
- Disclosure sentence added by this lane before the council: "Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a nested VM, with nothing checked by hand."
- COUNCIL/RESUBMIT-V3-anaconda-addon-PR-30-body round 1 (03:12-03:14 UTC): clean, 12 cuts, reader restated the lead. Revised as `PR-30/body-round2.md` (fold back to five sentences, the untested-typing clause restored, two skimmed sentences deleted) and sent to round 2.
- Round 2 (03:16-03:18 UTC): clean, 7 cuts, reader restated the lead. Final `PR-30/body.md` = cut text plus two restored security-grounds wordings and two skimmed sentences deleted (round-2 RESPONSES.md). style-check --kind pr-body: 0 failures, 1 warning (W12, answered in RESPONSES.md).
- Live check before queueing (03:23:48 UTC): `main` d19b7de, refs/pull/30/head 10761f1d; snapshot taken 03:03:15Z shows the PR still updated 2026-12-14T04:37:21Z.
- Transcript model mix of this lane (out.jsonl): 91 assistant messages at 03:2x UTC and 100 when SUMMARY.md was written, all anthropic/claude-opus-5-5. The 14 Dec Fable 5.2 step is taken from the RESUBMIT-CODE-anaconda-addon lane's NOTES.md and DECISION.md; that lane's transcript is on aws4, which didn't answer ssh at 03:2x UTC.

## Oneline revision (fepitre review 4946199391, 16 Dec)

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-16T13:07:14Z
guide read: qubes-anaconda-addon 2026-12-16T13:07:14Z
Writer model: Claude Opus 5.5 (this session, anthropic/claude-opus-5-5).

Oneline revision done 16 Dec: amend 675ffc75 / tree 543bd612; AST equal; shape ship (GPT 6.3 Astra); reply round clean; items RESUBMIT-V3-anaconda-addon-PR-30-oneline(-reply) queued. Duplication: `self.qubes_data.allow_usb_keyboard =` 0 on base, 1 on head. shortstat 3 -> 1 insertions.
