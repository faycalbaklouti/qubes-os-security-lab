# Responses, round 1 (plan), QubesOS/qubes-core-admin#1030

Author of the plan: Claude Fable 5.2. Two critics chose K (keep the tree), one chose R2 with additions; the fourth
critique (GPT) did not finish and does not count. The choice is K, recorded at the end of PLAN.md with the
reasons. Result of the round: 3 valid critiques, 6 blocking points. Each point is accepted or rejected below.

## Who wrote the kept code (asked by all three)

Accepted. Commit `323a8efc` (tree `54a5114e`) was written by Claude Opus 5.5 in lane REPLY-8867. That lane's
SUMMARY.md says "all steps ran on Opus 5.5 in this session, with no refusals and no fallback model", and the judge
that pushed it (JQ-REPLY-8867) also ran on Opus 5.5. No Gemini model wrote any part of it. I could not open that
lane's transcript from this host; the judge can. Claude Fable 5.2 read every line, keeps the tree and wrote the new
commit message. Both models are Anthropic's, so in the shape round only the verdicts of the OpenAI and Google
critics count as the independent review.

## ai-gateway/gemini/gemini-4-carbon

| Point | Answer |
|---|---|
| B1 provenance | Accepted, see above. |
| N2 deleting the chown rather than R3 | Agreed, kept. |
| N3 `test_613` flip, two separate integration tests | Agreed, kept. |
| N4 nits "only if R2 is triggered" | Not applied: the tree is kept. Both nits are in the tracker note. |
| N5 commit message content | Accepted. New message (`commit-message.txt`): the failure first, present tense, each sentence with its own subject, no paragraph about the tests, `backup:` prefix kept, `Fixes QubesOS/qubes-issues#8867` last, no `Co-authored-by`. One sentence on 2012 and #492 stays, because it answers ben-grande's "it might not hold true anymore". |
| N6 queue kind, signed push, FACTS | Accepted. Kind `pr-keep` with a bundle: same parent `e4f81ba1`, same tree `54a5114e`, new message. push.md asks for a signed force-push whose tree equals `54a5114e`, in one action with the new PR body, and names the pending TIGHTEN-POSTS item. FACTS.md carries the 4.3 facts. |

## ai-gateway/gemini/gemini-4-neon

| Point | Answer |
|---|---|
| B1 author not named; "adopt R2 so Fable writes the tree" | Naming: accepted. Rewriting for the sake of authorship: rejected. This lane's brief allows keeping code that meets the rules; the author is named and the independent review comes from other model families. |
| B2 `home-restore-*` not removed if `restore_backup()` fails | Rejected as a change to this tree (outcome d of the triage rule: reachable only through a failure nobody has seen). The directory leaks only when restore itself fails after creating it. That happens in none of the runs: stock, fixed, stock again, and restore's own chown disabled. The effect would be a leftover directory on a test machine after a test that already failed. Recorded in the tracker note. |
| B3 commit message, PR body, 4.3 | Accepted: message written; one judge action for push and body; 4.3 facts in FACTS.md. |
| B4 trade-off, duplication, path | The force-push argument: accepted and removed from the plan; K also force-pushes, and its real advantage is that the tested tree does not change. Duplication: rejected; one lookup of the dom0 user per function is how this repository writes it (`qubes/tests/integ/audio.py:79, 264, 312, 467, 560`, `qubes/tests/integ/backup.py:579`, `qubes/backup.py:449`, `qubes/api/admin.py:2601`). Path built from the user name where the archive uses the home directory's name: true, and latent; the two differ only for a dom0 user whose home is not named after the user, which no test machine has. Not changed in a kept tree (outcome d), recorded in the tracker note, to be fixed if the tree changes for another reason. |
| N5 helper names, `/var/tmp/test-backup` | Rejected. The mixin's helpers (`make_backup`, `restore_backup`, `fill_image`, `create_backup_vms`) have no underscore; the `mkdir` is `test_100`'s own pattern. |
| N6 links, attribution | Accepted in PLAN.md: comment URLs, and `test_102` named as the test ben-grande asked for, `test_103` as the regression test for the report. |
| N7, N8 plan prose | Accepted, PLAN.md revised. |
| N9 commit message prose | Accepted, see Carbon N5. |
| N10 decisions to keep | Noted. |

## anthropic/claude-opus-5-5

| Point | Answer |
|---|---|
| B1 author not named | Accepted, see above. |
| N2 "what I would do differently" | Accepted. That paragraph of DECISION.md is replaced by the evidence that one lookup per function is the repository's way. |
| N3 "if shrink, then R2" | Accepted: if the shape round asks for removals, exactly those are applied; a changed tree gets `test_613`, `test_102` and `test_103` run again in three states and a new tree hash. |
| N4 `test_102` docstring | Only if the tree changes; in the tracker note. |
| N5 "covers exactly this tree" | Accepted. DECISION.md and FACTS.md now say: the same patch on `qubes-core-dom0` 4.3.53, with the same test methods in the 4.3 version of the test module. |
| N6 4.3 facts | Accepted: `release4.3` has the same chown (`qubes/backup.py:472`); `git merge-tree` of the commit onto `release4.3` and onto `main` `54618967` exits 0. |
| N7 one judge action with the body edit | Accepted, in push.md. |
| N8 to N14 commit message | Accepted. The 2012 sentence no longer claims that tar ran as the user ("qvm-backup ran as the dom0 user and couldn't read root-owned files"). One term, "dom0 home". |

## Size

`git diff --shortstat` e4f81ba1..HEAD: before 3 files, +60 -6; after 3 files, +60 -6 (the tree is the same).
