# RESUBMIT-V3-core-admin-4 lane notes

Lane host: aws2. Lane dir on the lab host: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-4/.
Model: anthropic/claude-opus-5-5 for every step of this lane (lane.conf; family.note: the writer gate found Fable
unavailable at 2026-12-16T06:11:13Z and started the lane on Opus 5.5).

skills loaded: qubes-code-quality debe010d, qubes-description-quality 05feccfa, clear-human-communication bb48f5b4, qubes-submission-council cbac893b, qubes-maintainer-review 988273c9 2026-12-16T06:16:46Z
guide read: qubes-core-admin (references/repos/qubes-core-admin.md e20b9509) 2026-12-16T06:16:46Z
Also read before the first repository read: /srv/lanes/rules (BRIEF, PROOF, CLARITY, ISSUE-FIX, REVIEW), the sister lane
RESUBMIT-V3-core-admin-3 (NOTES.md, SUMMARY.md, its item, push.md, DECISION.md, FACTS.md and CI runner for #1014), the
five held items and their earlier lanes' DECISION.md, RESUBMIT-ATTRIB/attribution.json (entries for #1016, #1019,
#1022, #1024, #1025).

## State read

GitHub snapshot taken 2026-12-16T05:11:57Z; fork heads read again with git ls-remote at 06:17Z. Upstream main
fb2b66d8, release4.3 d092db8b.

| PR | head branch | head | commits | person's review or comment |
|---|---|---|---|---|
| #1016 | fix/getdate-timeout-and-singleflight | d70e16bf | 2 | none (codecov bot only) |
| #1019 | api-empty-payload-set | 4ab58507 | 1 | ben-grande 12 Dec 17:04Z `PipelineRetryFailed` (a CI command, no request) |
| #1022 | fix/admin-events-features-request | c15d3ca2 | 1 | none |
| #1024 | fix/backup-target-vm-hang | 255e6b4f | 1 | none |
| #1025 | fix/created-by-removed-qube | bc55cf91 | 2 | none |

All five heads equal the `replaces_head` of the held reworks, so the reworks still match.

## Who wrote the reused code (transcripts on aws2)

Model of every assistant message whose content touches the PR's files, from /srv/lanes/<lane>/attempt-*/out.jsonl:

- #1016, lane RESUBMIT-CODE-core-admin-w2b: claude-fable-5-2 (attempts 1-3) and claude-opus-5-5 (attempts 3, 4, 7).
  gemini-4-neon answered 39 messages of attempt 1; its tool calls that name the files wrote only lane notes and a
  handoff (side-findings note, FABLE-HANDOFF.md, SUMMARY.md), no code.
- #1019, #1022, #1024, lane RESUBMIT-CODE-core-admin-w2c: claude-fable-5-2 for every message on these files; one
  gemini-4-neon message in attempt 1 ran a status check (err.log, model list), no write.
- #1025, lane RESUBMIT-CODE-core-admin-w2d: claude-fable-5-2 for every message on these files (one claude-opus-5-5);
  the gemini-4-neon messages of attempt 1 read files and ran tests for #1030, no write to #1025 files or proofs.

## Commits built in this lane

Each final tree equals the held rework's tree; only the commit layout and the tests commits' messages are new
(messages by Claude Opus 5.5).

| PR | commits (base) | tree |
|---|---|---|
| #1016 | 1c64fea5 fix, 613e7306 tests (54618967) | 8e99ab47 |
| #1019 | 7539c660 fix, b89a29e0 tests (d6f47cb4) | 47280d1d |
| #1022 | 15f36f09 fix, 4169ccc3 tests (d6f47cb4) | 6b71803c |
| #1024 | 6e7dc3ba tests that pass on main, 1005d6e2 fix 1, ada986b4 fix 2, bb0af32c tests (d6f47cb4) | 250e367e |
| #1025 | cab7d9b6 fix, fefba24d tests (a9419362) | 5faa4510 |

`git diff --shortstat` against the base, PR head / this branch: #1016 +184 -5 / +118 -1; #1019 +21 -2 / +21 -2;
#1022 +13 -1 / +13 -1; #1024 +201 -4 / +96 -7; #1025 +62 -3 / +34 -2. None grew.

All five merge into main fb2b66d8 without conflict (`git merge-tree`). release4.3 d092db8b: the fix commits of
#1016, #1022 and both of #1024 cherry-pick cleanly; #1025 conflicts (lines around the change differ there);
#1019 is main only (release4.3 declares the two methods without `wants_payload`).

## CI

aws3 and aws4 did not answer on ssh at 06:18Z, so the container runs stayed on aws2, one at a time with nice 10,
in the image localhost/rcca-f41 the sister lane used (tools/ci-run.sh copied from it, with the pytest arguments
passed as one string).

## style-check WARNs, one sentence each

- #1019 fix commit `issue-ref` on `Fixes: 0843cf91 "..."`: that line names the commit that introduced the regression,
  in marmarek's own form (9fa3b63e and 16 more commits on main); the issue line `Fixes QubesOS/qubes-issues#11400` has
  the notifier's form.
- #1019 fix commit `S11 dash_semicolon` on line 7: the "--" is the option `qvm-notes --delete`, not a dash.
- #1022 fix commit and #1024 fix commits `prefix`: `api/admin:` (9fa3b63e by marmarek, 5 recent subjects) and
  `backup:` (ec10371a, 8a04abe4 by marmarek; 10 subjects in the history of `qubes/backup.py`) are this code's own
  prefixes.
- #1024 shape `old-tests` (2 lines removed): the class docstring now says "backup target" because the class tests
  qube targets too, and `run_backup()`'s `run_until_complete` line became the 10-second wait.
- #1025 fix commit `S11 dash_semicolon` on line 4: the "--" is the option `--paranoid-mode`.

- #1016, #1022 body `T6 self_reference` on line 9, "The fix commit cherry-picks cleanly onto release4.3": it names the commit a maintainer would cherry-pick, not the text itself.
- #1025 body `T6 self_reference` on "The commit doesn't cherry-pick onto release4.3": same reason, it tells the backporter which commit conflicts.
- #1016, #1022 body `S6 long_sentence` on the disclosure sentence: the rule asks for one sentence there, and it holds three facts (who found it, who wrote, who tested and where).
- #1019 body `lead` and `T1 framing_opener` on "On main, `qvm-firewall <qube> del` fails": the command is what the user meets, and "On main" keeps a reader from looking for the bug in 4.3; the plan critic asked for the failing command first and the cut round kept it.
- #1022 and #1025 body `lead` (the first sentence names `qvm-start-daemon`, `created-by-*`): those names are what a maintainer knows the component by; a plain-word lead ("a qube can stop a dom0 service") would hide which one.
- #1016 commit 6fdc4cb8, #1024 commits: style-check clean after the subject fix (the 63-character subject of the last #1024 commit was a FAIL and is now 50 characters; shape round 3 judged the final series).
- Proof READMEs (`--kind issue`, 0 failures each): the `W11 identifier_density` warnings are on file lists, commit tables and the CI and arms notes, where the file, test and commit names are the content a reviewer looks up; `lead` warnings are the PR link that opens each page (a proof page names its PR first); the `S6` and `S11` warnings on the 1016-r2 sources sentence and the failure note keep each log pointer next to the claim it backs.

## Kernel restarts

The JS kernel of this session restarted twice (after a stopped search cell at about 06:43Z and after an idle park at about 07:45Z). Only helper variables were lost; files, branches and the CI queue were unaffected. These were not context compactions.
