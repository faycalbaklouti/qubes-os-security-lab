# Lane RESUBMIT-V3-BawdyAnarchist-quBSD: notes

Model: Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`; `family.note`: "Fable unavailable at start ... writer model anthropic/claude-fable-5-2 -> anthropic/claude-opus-5-5 (writer gate)"). Host `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636. Transcript: `/srv/lanes/RESUBMIT-V3-BawdyAnarchist-quBSD/out.jsonl` on aws2.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T03:33Z (before the first read of the repository)

guide read: none exists for quBSD (no `references/repos/quBSD.md` in the code skill, no `STYLE-*/repos/quBSD.md` on the lab host, no entry in `references/repos.md`). The repository's norms come from its own history: the earlier lane's `REPO-NORMS.md` (15 Dec), re-checked here on `main` `19a380f` (no CI files, no test suite, broker built by hand, no component prefixes in subjects), 2026-12-16T03:44Z.

## Timeline (UTC, 16 Dec)

Steps 1 to 9 ran between the lane start (03:31) and 03:44, in this order:

1. AGENTS.md rules, the four skills, DUP-999 INSTRUCTIONS.md, REVIEW/PROOF/CLARITY rules and the judge-queue README read.
2. GitHub snapshot (taken 03:03Z): #14 open, not a draft, no comment, no review, no label; head `286891d`, one commit, 1 file, +2/-2.
3. Earlier rework RESUBMIT-CODE-BawdyAnarchist-quBSD read (DECISION, PLAN, FACTS, REPO-NORMS, push.md; held only because it predates the 15 Dec standards).
4. `git ls-remote`: upstream `main` `19a380f` (was `54b18b3` on 15 Dec), `refs/pull/14/head` `286891d` (= our fork's branch), `refs/pull/14/merge` `5b8aa89`.
5. Transcripts: no `/srv/lanes/QUBSD-14`, `/srv/lanes/JQ10` or `/srv/lanes/RESUBMIT-CODE-BawdyAnarchist-quBSD` on aws2.
6. Blobless clone of upstream in `scratch/work/qubsd`: no commit under `c_code/` in `ff1a077..19a380f` (38 commits, all shell scripts, docs and housekeeping); `main:c_code/xephyr-xclip.c` = `ff1a077:c_code/xephyr-xclip.c` = blob `076d9a39`; `pr14:c_code/xephyr-xclip.c` = blob `b9da3c19`; lines 771 and 773 on `main` still set 1.
7. Duplicates: `docs/submissions.md` lists only our #14 and #13; the only open PR on the repository is ours (anonymous API); search `xephyr` finds #13, #14 and the unrelated #9. Queue: `RESUBMIT-V3-ISSUES-other-1-quBSD-13` (issue edit of #13, `[sec:low]`, refers to #14), `PRIORITY-REJUDGE-20261215-BawdyAnarchist-quBSD-13` (held, superseded by that item), `QUBSD-14-pr14-rebase` and `QUBSD-14-issue13-comment` (done, 12 Dec).
8. The proof's `0001-xephyr-xclip.patch` applied to `ff1a077` gives blob `b9da3c19`: the PR's file is exactly the tested fix.
9. The maintainer's own words on the broker (issue #9, 24 Jul 2025): it "doesnt actually expose the clipboard to any other display until the user inputs a raw Keypress event only detectable on :0".

Later steps (times from the files and the transcript):

- 03:44-03:48 DECISION.md and PLAN.md. 03:49-03:51 council round 1 (`--kind plan`, GPT 6.3 Astra): blocking, 5 points, CHOICE B and T2 like the plan. Every point is answered in `COUNCIL/RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14/round-1/RESPONSES.md`: 4 fixed in the plan and the decision record, 1 rejected (the models table is the pipeline's job), and the trailer is now `Related to #13`.
- 03:50 the two lines written again with the editor in a worktree of `ff1a077` (blob `b9da3c19`, `PR-14/logs/rewrite.txt`); 03:51 commit `2887993` (tree `30ed3291`, unsigned, our identity, no trailers). `style-check --kind commit-msg` and `--kind shape`: 0 failures, 0 warnings.
- 03:59-04:00 council round 2 (`--kind shape` on tree `30ed3291`, GPT 6.3 Astra): `ship`, 0 blocking points; RESPONSES.md and TREE.txt in the round folder.
- 03:59 the session moved from the `anthropic` route to `ai-gateway-anthropic` after a provider failure. Same model, Claude Opus 5.5 (transcript: 55 assistant messages on `anthropic/claude-opus-5-5` up to 03:58Z, then `ai-gateway-anthropic/claude-opus-5-5`).
- 04:01 prose_writer.py run 1 (Claude Opus 5.5): the testing fold had seven sentences and the precondition sat in the second paragraph, because my fact sheet listed seven testing facts and didn't place the grounds. FACTS.md was fixed, and run 2 (04:04) met both rules. `style-check --kind pr-body` on run 2 then failed `security-grounds` ("missing: what was shown": the detector needs an observation verb such as "reproduced" or "shown" in the first two paragraphs) and warned T6 on "This change". FACTS.md got the two wording hints, and run 3 started at 04:06. No council round was spent on runs 1 and 2 (`PR-14/logs/body-writer-run1.md`, `body-writer-run2.md`).
- 04:05 bundle `quBSD-14-v3.bundle` built and checked in a fresh clone of upstream (`PR-14/logs/bundle-verify.txt`); push.md written.

- 04:09 writer run 3 (Claude Opus 5.5): failed `security-grounds` (no attacker word) and put `Related to #13` above the folds. FACTS.md got a shape list ("a malicious program", trailer last). 04:13 run 4: `style-check` 0 failures; I added the disclosure sentence.
- 04:13-04:15 prose round 1 (body and title, GPT 6.3 Astra): 10 cuts, body reader 0 points, title reader point 2 (rejected: title = commit subject plus tag). body-r2.md = cut text, with "I reproduced this" restored, one split sentence rejoined, and the "main hasn't changed" sentence dropped (testing fold at 5 sentences).
- 04:17-04:19 prose round 2 (body, GPT 6.3 Astra): clean. Final body = cut text plus the same restored phrase; `style-check` 0 failures, 2 warnings (answered in SUMMARY.md).
- 04:22 `git ls-remote`: `main` `19a380f`, PR head `286891d`, both unchanged; snapshot of 04:07Z shows no new activity on #14.
- 04:23 queue item `JUDGE-QUEUE/items/RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14.json` (`pr-revision`), checked on the lab host: every path exists, and the body and bundle hashes match.

Duplication (C3.7): `g_clip.ctrl_dn =` has 2 places on base and 2 on head, and `g_clip.shift_dn =` has 2 and 2. Size: `git diff --shortstat ff1a077 2887993`: `1 file changed, 2 insertions(+), 2 deletions(-)`, the same as `286891d` (did not grow).
