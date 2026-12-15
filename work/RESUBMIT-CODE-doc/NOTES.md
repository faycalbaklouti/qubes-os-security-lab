# RESUBMIT-CODE-doc lane notes

host: aws2 (qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636); lab host aws boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725
model: this lane runs as Claude Fable 5.2 (writer marker present in the lane dir)

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication (+ rules REVIEW-RULES, PROOF-RULES) 2026-12-14T13:49Z

## 14:36 UTC: rules changed during the session, re-read

- /root/.omo/agent/AGENTS.md (changed 14:13) and /srv/lanes/AGENTS.md (changed 14:27): full model disclosure (user, 14 Dec: "always disclose fully which models used for all steps in all issue/PRs"): every issue and PR body carries `Models used: finding by <model>, verification by <model>, patch by <model>, review by <models>, text by <model>.` before `Written with AI assistance.`, taken from the lane and council records (transcript model mix), never from memory; existing items get the line in the rework. Prose moved to Fable 5.2 (PROSE-AB-20261214), Opus 5.5 when Fable declines, never Gemini; texts are written by remote writer lanes and posted by judges.
- Effect on this lane: FACTS.md of each PR carries the model record for that line. The brief still says the PR body is not written here; a prose step writes it from FACTS.md.

skills loaded: qubes-submission-council (re-read in full after its 14:11 change), qubes-description-quality (D2.1 item 5 and D6 row 12 re-read after its 13:59 change), qubes-code-quality, clear-human-communication 2026-12-14T14:36Z

## 15:37-15:45 UTC: skills and repository guide re-read after their 15:17 and 15:26 updates

guide read: qubes-doc 2026-12-14T15:37Z (`qubes-code-quality/references/repos/qubes-doc.md`, `references/families/docs.md`, `qubes-description-quality/references/doc-style.md`). The guide was installed at 15:17 UTC, after this lane's first edits (14:15 UTC); until then the lane worked from `STYLE-PROSE-DOCS-SEC/DOCS.md` on the lab host, which is the same text as doc-style.md. Both commits were checked against the guide after reading it: Test row (Read the Docs build) and Lint row (sphinx-lint on the changed files) are what the lane ran; subjects have 43 and 49 characters (repository median 44, p90 57); one change per commit.

skills loaded: qubes-code-quality (full re-read, version of 15:17), qubes-description-quality (full re-read, version of 15:17), qubes-submission-council (full re-read, version of 15:26), clear-human-communication 2026-12-14T15:38Z

New since the first load, and applied: C0.0 guide first; C1.2 four-line owner note (in each DECISION.md); C3.7 counts (in each DECISION.md); C3.8 triage with shortstat (in each round's RESPONSES.md); `style-check` on every commit message, on each final tree (`--kind shape`) and on the proof READMEs (`--kind issue`).

## style-check results (wrapper with the spaCy detectors and the denylist)

- PR-1787 commit message, 15:41 UTC: 0 failures, 0 warnings (`--all-linguistics` too). The version before had 2 warnings (T1 framing opener, W12 possessive), both fixed by rewording.
- PR-1787 tree `a21020259af9b1281331ed85d577d952d69df073`, `--kind shape --base origin/main`: 0 failures, 0 warnings; "size: 0 changed non-test code lines" (the checker doesn't count .rst as code; `git diff --numstat` says 2 and 2).
- PR-1788 commit message, 15:39 UTC: 0 failures, 0 warnings (`--all-linguistics` too).
- PR-1788 tree `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83`, `--kind shape --base origin/main`: 0 failures, 0 warnings (`git diff --numstat`: 6 and 2).

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-14T16:10Z (reload after the second context compaction)
guide read: qubes-doc 2026-12-14T16:10Z (references/repos/qubes-doc.md, again after the compaction)
Note on order: one page edit (quotes around $f_enc on the step 8 line this change already replaces) and the reworded commit message for PR 1788 were made after the compaction and before this reload. Both were checked again against the reloaded skills and the guide right after it (C2.1, C3.3, C5.1; D0 on the message); the outcome is in PR-1788 round-2 RESPONSES.md.

## 16:00-17:20 UTC: after the second compaction

Outcome of the two things done before the skill reload (see the note above): the quotes around `$f_enc` were taken out again at 16:13 UTC, after the reload and after reading the review of qubes-doc#1052. The page is byte for byte the tree that council round 2 reviewed (`3f3e1257`). The reworded commit message stayed and was checked against D0 and the guide (commit `8fd757e1`). Reasons: PR-1788 round 2 `RESPONSES.md`, points G3 and N4.

### style-check results (final)

- PR-1788 commit message (`PR-1788/style-commit-msg.txt`): 0 failures, 0 warnings. With `--all-linguistics` one low-confidence hint, S2 heavy_subject on the first sentence of the body: its subject is "Steps 6 and 8", so it was left.
- PR-1788 tree `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83`, `--kind shape --base origin/main` (`PR-1788/style-shape.txt`): 0 failures, 0 warnings.
- PR-1787 commit message and tree `a21020259af9b1281331ed85d577d952d69df073` (`PR-1787/style-commit-msg.txt`, `style-shape.txt`): 0 failures, 0 warnings, run again at 17:18 UTC.
- Proof README of 1787, `--kind issue --repo QubesOS/qubes-doc` with the tagged title (`PR-1787/style-proof-readme.txt`): 0 failures, 1 warning. WARN S6 long_sentence on the `Models used:` line: the line has the form the rule prescribes and names five steps, so it stays one sentence.
- Proof README of 1788 (`PR-1788/style-proof-readme.txt`): 0 failures, 1 warning, the same line and the same reason.
- Before the rewrite the two READMEs had 3 and 2 failures (no model line, no disclosure line, KSM named outside a timing claim) and 20 and 22 warnings. All were fixed by rewriting: environment data moved into code blocks, sentences split, the security grounds moved into the first paragraph (the checker wants them there when the title carries `[sec:low]`).

### Duplication counts (C3.7)

- PR 1787, `qubes.ConnectTCP` policy rules with `*`: 2 places on base, 0 on head; rules with a port: 1 on base, 3 on head. Nothing new is computed twice.
- PR 1788, `scrypt dec`: 3 places on base, 3 on head (the PR head had 4). `find ... | sort -V | while read` loops: 1 on base, 1 on head (the PR head had 2). `tmp=$(mktemp)` and `rm "$tmp"`: 0 on base, 2 each on head. M is greater than N there because steps 6 and 8 are separate console blocks that a reader runs on their own, and step 8 is repeated for every qube; all three shape critics looked at one shared file and rejected it.

### Things that went wrong and how they were repaired

- 16:13 UTC: I stopped a proof pass in the middle of two trials. Each trial flips one bit of a test backup in place and flips it back at its end, so the stop left one flipped bit in the gzip backup and one in the uncompressed backup. The next pass noticed it (its sums differed from the earlier logs) and I stopped that one too. `scratch/unflip.py` recomputed both offsets from the trials' fixed seeds and flipped the bits back. All three backup files then had the sha256 sums that dom0 printed when it made them (`proof-work/logs/backups.txt`), and the final pass (16:26-16:37 UTC) started from those and ended with the same sums. Its logs are line for line those of the pass at 15:25 UTC, apart from time stamps and commit ids.
- The timing figure in the plan and in council rounds 1 and 2 (5.1 s per `scrypt` run) was measured in a container on this lane host, a busy virtual machine whose kernel has KSM switched on (`/sys/kernel/mm/ksm/run` = 1, 0 pages shared). Timing claims have to come from a host without KSM. Measured again at 16:41 UTC on an idle bare-metal Qubes OS 4.3.2 dom0 with KSM off (the host's lock held, no qube, no package change, own directory removed afterwards): 2.4 s per run, 2.5 s per part for the form of this change, 4.9 s for two runs. The ratio that the design decision rests on is the same. PLAN.md, DECISION.md, EVIDENCE.md, the proof README, FACTS.md and TRACKER-NOTES.md now carry the bare-metal figures; the old output stays in `PR-1788/design-tests/timing.out` and is not in the proof folder.

### Final check, qubes-code-quality C8 (rows a lane checks; row 13's signature is the judge's)

| # | PR 1787 | PR 1788 |
|---|---|---|
| 1 guide read first | the guide was installed at 15:17 UTC, after the first edits; until then the same text from the style study on the lab host; both commits re-checked against the guide at 15:37 and 16:10 UTC | same |
| 2 allowed to send | revision of our own open `sec` PR; no review to answer first; no duplicate (queue and thread checked 17:16 UTC) | same |
| 3 reproduced on main `43dfee9c` | `logs/connecttcp.txt`, "Page as written" sections | `logs/10-restore.txt` line 276 and the three flip logs |
| 4 owner note | `PR-1787/DECISION.md` | `PR-1788/DECISION.md` |
| 5 duplication counts | above | above |
| 6 findings triaged with shortstat | `RESPONSES.md` of rounds 1-3 | `RESPONSES.md` of rounds 1-3 |
| 7 changed lines | 2 insertions, 2 deletions; one reason per hunk in DECISION.md | 6 insertions, 2 deletions; one reason per hunk in DECISION.md |
| 8 the guide's test and lint | Sphinx `-W` build exit 0 with 0 warnings on main and on the commit; sphinx-lint clean (`logs/sphinx-build.txt`) | same |
| 9 three arms | page as written, changed, reverted in `logs/connecttcp.txt` (the repository has no test fixtures) | page as written, changed, reverted in `logs/10-restore.txt` |
| 10 run in its real target | the page's examples typed on bare-metal Qubes OS 4.3.2, must-keep-working list in the README | backups made by Qubes OS 4.3.2, restored on a system without Qubes tools as the page intends, must-keep-working list in the README |
| 11 commit message check, one commit, no trailer | `style-commit-msg.txt`; bundle check: 1 commit, no trailers | same |
| 12 shape review by another family says ship for this tree | round 3: GPT 6.3 Astra and Gemini 4 Neon ship, tree `a2102025`; `style-shape.txt` clean | round 3: GPT 6.3 Astra and Gemini 4 Neon ship, tree `3f3e1257`; `style-shape.txt` clean |
| 13 identity | author and committer faycalbaklouti noreply, unsigned for the judge to sign | same |
| 14 revision rules | no review or comment by another person (17:16 UTC); the diff shrank from +4/-2 to +2/-2 | no review or comment by another person; the diff shrank from +16/-1 to +6/-2 |
| 15 mailing-list patch | n/a | n/a |
| 16 text | not written here; FACTS.md and traces.md for the prose step | same |

### Cleanup

- Bare-metal hosts: the three test qubes, the policy file and the work directories were removed after the runs of 14:34-15:06 UTC; the timing directory was removed at 16:41 UTC. Start and end lines are in each host's `/root/e2e/SWAP.log`. No VM was created anywhere and no package was changed.
- Lane host: the 510 MB of test archives under `PR-1788/design-tests/evil` are deleted before the sync; `scripts/design/mk-evil.py` in the proof folder rebuilds them from a backup.

