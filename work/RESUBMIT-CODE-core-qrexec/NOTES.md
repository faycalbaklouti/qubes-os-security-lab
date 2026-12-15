# RESUBMIT-CODE-core-qrexec lane notes

Host: aws2 (qubes-lab-aws2), boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636. Model: Claude Fable 5.2 wrote everything in this file, the commit and every file of this lane that the queue item lists. The council's round summaries are the council tool's and the critics' answers are the critics'. Ten turns of the first attempt (16:09Z to 16:14Z) ran on Gemini 4 Neon after a provider error and wrote none of it (SUMMARY.md, model record).

skills loaded: qubes-code-quality (+references/repos.md), qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review 2026-12-14T13:48:21Z
guide read: qubes-core-qrexec 2026-12-14T13:51Z (the STYLE-QREXEC-IPC copy on the lab host and its family guide, before the first read of the repository at 13:59Z and the first edit at 14:48Z)
skills loaded again: qubes-code-quality (SKILL.md, references/repos/qubes-core-qrexec.md, references/families/qrexec-ipc.md), qubes-description-quality, qubes-submission-council 2026-12-14T15:25Z. Reason: no compaction, but the skills were reinstalled on this host at 15:17Z. The installed guide for qubes-core-qrexec has the same sections as the copy read at 13:51Z plus a top table (Test, Lint, Reuse, Fixtures); nothing in it changes the patch. The last code edit was at 14:48Z, the last commit-message edit at 15:17Z; after the reload I checked the final tree and message against the new text (below) and changed nothing.
skills loaded again: qubes-code-quality (SKILL.md, references/repos/qubes-core-qrexec.md), qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-14T15:39:51Z. Reason: context compaction at 15:39Z. This line was added at 18:10Z from the first attempt's transcript, which shows the five reads right after the compaction and before the next edit (15:43Z); the first attempt ended before it wrote the line.
skills loaded again: qubes-code-quality (SKILL.md, references/repos/qubes-core-qrexec.md), qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-14T16:18:55Z. Reason: second attempt of the lane, a new session started by the orchestrator at 16:16Z after the Gemini span of 16:09Z to 16:14Z.
skills loaded again: qubes-submission-council, qubes-description-quality, qubes-code-quality (SKILL.md, references/repos/qubes-core-qrexec.md, references/families/qrexec-ipc.md), clear-human-communication, qubes-maintainer-review 2026-12-14T17:28:26Z. Reason: the session was reloaded at 16:48Z and woke at 17:20Z without its earlier context. No file was edited between the reload and this line.
skills loaded again: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-14T19:18:33Z. Reason: third attempt of the lane, a new session started by the orchestrator at 19:12Z after the second attempt ended on provider timeouts at 18:44Z. Three of the skills and the checker were also reinstalled at 17:59Z to 18:00Z, after the 17:28Z reload. No file was edited in this session before this line.

## Owner note (C1.2)

1. Owner: `AllowResolution.execute()` in qrexec/policy/parser.py builds the policy answer; its RemoteVM branch is the only place that builds `TRANSPORT_RPC+<target>+<service>`. `AllowResolution.target` holds the resolved target. Trust domain: dom0's policy engine; the requested target is input from the calling qube.
2. Existing helper: the branch's own `target_info` entry, whose `name` is set by `get_system_info()` (qrexec/utils.py:171), read the same way at parser.py:1874. Fixtures: `TC_40_evaluate`, `_SYSTEM_INFO`, `patch_system_info()`, `gen_req`, `parser.StringPolicy` in qrexec/tests/policy/parser.py.
3. Siblings: the dom0, `@dispvm` and default branches of the same function write the resolved target into `target=` and keep `requested_target=` as the caller's value.
4. Places this patch will change: parser.py line 849 (one token), and two tests appended to `TC_40_evaluate`.

## Duplication counts (C3.7)

- transport service built in: 1 place on base, 1 on head.
- `uuid_to_name()` calls in parser.py: 3 on base, 3 on head (the posted head b545286 had 4).
- reads of an entry's `name` in parser.py: 1 on base (line 1874), 2 on head (line 849). Reason: the branch reads the entry it already looked up instead of calling the helper again.
- loops, filters, conditions, `except` blocks, helpers added: none.
- tests: the complete expected answer of an `execute()` test (a block that starts with `user=DEFAULT`): 10 on base, 12 on head. Reason: it is the class's own form for these tests, and the two new answers differ in `requested_target=`; style_check.py reports it as two `test-copy` warnings.

## Triage of review findings (C3.8)

| Round | Finding | Outcome | shortstat before -> after |
|---|---|---|---|
| 1 plan | one test is too few (3 critics) | (a) fixed in the plan: two tests, the second with a UUID redirect; no new branch | n/a (no code yet) |
| 1 plan | reasons for B over A partly wrong | (a) corrected in PLAN.md and DECISION.md | n/a |
| 2 patch | the message claims delivery, the test shows the argument (GPT, blocking) | (a) fixed in the commit message | 44+/1- -> 44+/1- |
| 2 patch | split the 89-column UUID literal (GPT, optional) | (d) rejected: `test_087` to `test_089` write it the same way, pylint skips tests, black keeps it | same |
| 3 patch | "the one ... chose" (3 critics) | (a) fixed in the commit message | same |
| 4 shape | inline the one-use `request` local (Gemini) | (d) rejected: 81 columns, black wraps it to three lines | same |
| 4 shape | `KeyError` for a hand-built entry without `name`; a transport that expected `uuid:` | recorded as limits in FACTS.md; no code | same |

Nothing was (b) (new branch) or (c) (own tracker item) from the reviews. Tracker notes from the work itself are in SUMMARY.md.

## Checker output on the final tree and message (15:26Z)

    $ style_check.py --kind shape --git repo --base origin/main
    INFO tree: ce404c673990757b8aa7b1de00735face6451a8a (record this hash with the shape review; push only this tree)
    INFO size: 2 changed non-test code lines (above 30 needs a written reason, C3.1)
    INFO test-ratio: 32 test code lines for 1 non-test lines
    WARN test-copy: qrexec/tests/policy/parser.py:2739-2747 written 7 times; use the module's fixture or one helper (C4.3)
    WARN test-copy: qrexec/tests/policy/parser.py:2762-2770 written 7 times; use the module's fixture or one helper (C4.3)
    INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
    result: 0 failures, 2 warnings

Sentence for the two warnings: the block is the complete expected answer that every `execute()` test of this class asserts inline (`test_120` to `test_134`); the two new ones differ in `requested_target=`, and all three shape reviewers kept them.

    $ style_check.py --kind commit-msg --repo QubesOS/qubes-core-qrexec commit-msg.txt   (with spaCy 3.8.21)
    INFO subject: 58 characters; QubesOS/qubes-core-qrexec subjects: median 41, p90 56
    INFO S2 heavy_subject: [low] line 3: "A call to a RemoteVM chosen in the "ask" prompt" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 0 warnings

Re-read for the low note: kept. The subject follows the issue's own title ("Qrexec call to a RemoteVM fails if the original target was `@default`"), and the sentence passed three critics in rounds 2 to 4.

## Hunks, one sentence each (C0.1)

- parser.py:849, `{request.target}` -> `{target_info['name']}`: the relay must be told the target the policy resolved, by the name it can look up.
- `test_135_execute_remotevm_chosen_in_ask`: the case of qubes-issues#10914; fails on main with `+@default+`.
- `test_136_execute_remotevm_redirected_by_uuid`: the redirect case, written with a UUID so that it also fails if the line used the raw target.

## Second attempt (16:16Z onward): what was redone and checked

The first attempt ran on Claude Fable 5.2 until 16:07:37Z. Anthropic then answered "out of credit", and the retry engine ran ten turns (16:09:01Z to 16:14:36Z) on Gemini 4 Neon. Those turns ran the checker and the unchanged assembly script, copied files to the lab host, and wrote `notes/CREDIT-BLIP-HANDOFF.md`, an interim `SUMMARY.md` and `STATUS`. They wrote no FACTS.md, push.md, bundle or queue item.

Everything below was done in the second attempt, on Claude Fable 5.2 only (`notes/session_models.py`; spans in SUMMARY.md). At 16:45Z a second billing error moved two turns to the gateway route of the same model. The session was reloaded at 16:48Z and went on at 17:20Z.

- The Gemini-written note was read as a list of claims to check. Checked again from the files and transcripts: the commit, tree and identity; both patch files against their trees; the models of the twelve critic sessions (`notes/critic_models.py`); the council record on the lab host against the local one; the live PR thread (17:54Z, unchanged since 15:42Z).
- Proof folder: assembled again with `notes/assemble_proof.py` and put on the lab host in place of the copy from the Gemini span (`notes/sync_proof.sh`; 85 files, the same manifest hash on both sides).
- Proof page (`notes/proof-README.md`), edits of this attempt, each after a check against the logs:
  - The page said setup.txt lists the policy file. That log shows the policy as first installed, without the rule for the redirect by UUID. The page now says so, points to `kit/policy.in` (now also in the first fold of traces.md) and says what the hash in each log header is.
  - The list of what was changed in the logs is complete now (`notes/compare_published.py`: 322 changed lines in 28 live logs, 11 in 25 unit and build logs, 41 in 24 kit files, none unexplained). The dom0 test service's name, the screenshot path and the path of the package-swap log were missing from it, and so were two strings that differ only in the scripts.
  - The "Denied" notification in run 3's screenshot is explained: the UUID case ran 8 to 12 seconds before the capture, and dom0 denied the relay's forwarded call.
  - "every script ... used" became "the scripts ... these runs used": two helper scripts are not published (`abort-arm.sh`, `close-orphan-prompt.sh`; they stopped the discarded first try and closed another lane's orphaned prompt).
  - The model line has the finding step now, from the attribution record (`RESUBMIT-ATTRIB/attribution.json` on the lab host).
  - Wording: the two sentences that had W11 warnings in the 16:09Z check carry fewer identifiers, "run" no longer names a pass of the test suite, and four sentences the checker marked for a re-read are plainer.
- Checker on the final page, `style_check.py --kind issue`: 0 failures, 0 warnings (`PR-263/style-proof-readme.txt`). The low-confidence notes that remain are passives whose subject is the topic, which S3 allows, and subject-length notes on sentences I re-read and kept.
- Checker on the final branch and message, run again at 18:03Z: the same output as above (`PR-263/style-shape.txt`, `PR-263/style-commit-msg.txt`).
- Bundle `PR-263/qubes-core-qrexec-263-rev.bundle` (`notes/make_bundle.sh`): one commit on `af105736`, commit `f2ac6b7e`, tree `ce404c67`, the required identity, unsigned, no trailers, message equal to `commit-msg.txt`, diff equal to the checkout's. `git format-patch -1` of it is byte for byte the file the shape round read (sha256 `2b1f69fcd47c65c6392d0c7e164334c304f735e79899a3104a8dbdf3b8b037fa`).
- DECISION.md: the two places that said "about 45" and "once the tree is final" carry the final figure, and the line on the other lane's body edit says that the orchestrator holds it.

## Third attempt (19:12Z onward): what was checked and finished

The second attempt ended at 18:44Z on provider timeouts. Its last edit was this file at 18:22Z. It had written FACTS.md, push.md, the bundle, TRACKER-NOTES.md and the section above, and had copied only the proof folder to the lab host. The queue item, the final SUMMARY.md and STATUS were missing. This attempt runs on `anthropic/claude-fable-5-2` (its own transcript, read again before the last files were written; counts in SUMMARY.md).

- Models were taken from the three transcripts, not from the notes (`notes/session_models.py`). First attempt: 235 messages on Claude Fable 5.2, then 10 on Gemini 4 Neon (16:09:01Z to 16:14:36Z). Second attempt: 143 messages, all on Claude Fable 5.2, 11 of them through the gateway route. The ten Gemini turns wrote three files: `notes/CREDIT-BLIP-HANDOFF.md`, the interim `SUMMARY.md` and `STATUS`. They also ran `notes/assemble_proof.py` unchanged and copied files to the lab host.
- Leftovers, checked directly at 19:17Z: no process, container or council run of this lane. On the bare-metal test machine: no qube, policy file or service file of this lane, the official packages installed, `rpm -V` exit 0.
- Commit and bundle, checked at 19:19Z in a fresh clone of `main`: commit `f2ac6b7e`, tree `ce404c67`, one commit on `af105736`, the required identity, unsigned, no trailers. The bundle's sha256 is the one in push.md, and `git format-patch -1` of its commit equals the file the shape round read. The bundle was not built again, so the hash in push.md still holds.
- Skills: three skills and the checker were reinstalled at 17:59Z to 18:00Z, after the second attempt's reload. I read them again at 19:18Z. One thing differs for this item: the fixed 24-hour wait before a revision is gone (code skill C6.2, queue README). push.md step 1, DECISION.md and row 14 below no longer name it. `not_before` is empty either way, because nobody has written on the PR. Nothing in the new text changes the patch: the checker on the branch and on the message, run again at 19:27Z, prints what `PR-263/style-shape.txt` and `PR-263/style-commit-msg.txt` hold.
- PR thread, read again at 19:22Z (`PR-263/live6/`, `notes/parse_live.py`): every file equals the 17:54Z copy. This host and the lab host had used up their anonymous API allowance, so the read ran from another lab machine. FACTS.md and push.md carry the new time.
- Proof folder: the local copy and the one on the lab host have the same manifest hash (`ce96482a...`, 85 files).
- Scratch removed at 19:27Z: this lane's four container images, its copy of the checker's Python environment, and the test RPMs on the bare-metal machine. The same RPM files stay in `build/rpms/` here.
- `TRACKER-NOTES.md`: the checker (`--kind issue`) gave 12 high-confidence warnings on the second attempt's text (semicolons, parentheses, more than two identifiers in a sentence). I wrote the two tracker notes again with the same facts. On the two tracker sections alone it now gives no warning and two failures, the `Models used:` line and the disclosure line, which an issue needs and a lane's tracker note doesn't have. On the whole file it also fails on the lane name, the qube name and the word "orchestrator" in the last section, which is internal and says so.
- The 4.4 limit: an R4.4 development lab image exists on one KVM host. The first attempt asked for capacity four times (14:07Z to 15:42Z) and got `CAPACITY WAIT` each time. At 19:33Z that host answered `CAPACITY OK`. I started no lab: the brief asks for the proof the PR claims, which is the 4.3.2 one, and SUMMARY.md tells the orchestrator that the run is possible now.
- Written in this attempt: this section, the final `SUMMARY.md`, the queue item and `STATUS`. Edited: the thread times in FACTS.md and push.md, one sentence in push.md and one in DECISION.md about the dropped wait, and rows 2 and 14 below.

## C8, rows 1 to 16 (the signature is the judge's)

Checked again at 19:28Z against the code skill as reinstalled at 17:59Z.

| # | Check | Result | Evidence |
|---|---|---|---|
| 1 | Guide read before the first edit | yes | `guide read:` 13:51Z; first edit 14:47Z |
| 2 | Allowed to send | yes | a revision of our own open PR; demonstrated security issue and the maintainer's own report (QubesOS/qubes-issues#10914); Qubes asks for AI disclosure, nothing more; repository active; no other PR for this code (`PR-263/live6/search_*.json`) |
| 3 | Reproduced on current `main`, SHA recorded | yes, with limits | unit: the two tests fail on `af105736` plus the tests; live: official 4.3.15-1 (run 1 and run 3). `main` (4.4) was not run live |
| 4 | Owner note; logic in the owner; helpers and fixtures reused | yes | "Owner note" above against the diff |
| 5 | Duplication counts | yes | "Duplication counts" above |
| 6 | Review findings triaged, shortstat before and after | yes | "Triage" above; `PR-263/SHORTSTAT.txt` |
| 7 | Changed non-test lines counted, every hunk needed, nothing beyond the bug | yes | numstat 1/1 in parser.py, 43/0 in the tests; "Hunks" above; the `uuid:` request case changes with the bug and is a fact for the text |
| 8 | Guide's lint and test commands pass, compared with `main`, packaging in step | yes | proof folder `logs/unit/`; no new file, so no packaging list changes |
| 9 | Three arms in the repository's fixtures; test ratio | yes | `logs/unit/ci-image.txt`; 32 test code lines, below the 60 from which the 3:1 limit counts (`PR-263/style-shape.txt`) |
| 10 | Built as shipped, run in its real target before and after, must-keep-working list | yes for 4.3.15 | RPMs in dom0 of Qubes OS 4.3.2, three runs, twelve cases; no 4.4 system for `main` |
| 11 | Commit message check; clean history; no co-author trailer | yes | `PR-263/style-commit-msg.txt`; one commit; bundle check |
| 12 | Shape review by another family says ship for this tree; shape check | yes | council round 4, `TREE`; `PR-263/style-shape.txt`, 0 FAIL, a sentence for the two WARN above |
| 13 | Signed tree equals the reviewed tree; identity | identity yes; signature is the judge's | bundle check |
| 14 | Revisions: only what was asked, diff not larger | yes | no review or comment by a person (19:22Z), so nobody asked for anything; the rework applies the rules of 14 Dec; 79+/1- before, 44+/1- after |
| 15 | Mailing-list patch rules | n/a | |
| 16 | Text passed D6 and the checker | proof page yes; the PR body is the prose step's | `PR-263/style-proof-readme.txt` |
