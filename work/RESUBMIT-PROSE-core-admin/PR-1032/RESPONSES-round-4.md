# RESPONSES, council RESUBMIT-PROSE-core-admin-1032, round 4 (prose)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). Written 15 Dec 2026.

Valid critiques: openai/gpt-6.3-astra (3 blocking) and ai-gateway/gemini/gemini-4-neon (1 blocking). ai-gateway/gemini/gemini-4-carbon timed out with only its routing line (not done). Revised body: sha256 1b072d7c...

## New evidence for the complete logs

On 15 Dec 2026 I ran the unit arms and the container run again, on the exact commit db5f38c6 (tree a9842ffc) and on its parent `main` 54618967, with the published `arms.sh` and `ci-run.sh` and the same Fedora 41 image (id 904d8678). Every log is kept: the complete `tests.log` of each unit run, and the complete `tests.log`, `pylint.log`, `mypy.log` and `black.log` of both container runs, with versions, exit codes, failing ids and environment. They are in `proof-for-publish/QubesOS__qubes-core-admin__1032-checks/` in this lane dir (its README is passed to this round as context). The queue item names that folder as its proof, so the publisher puts it in the tracker and replaces `PROOF_URL` and `PROOF_BASE` in the body with its permalinks. The new unit run tests db5f38c6 itself, so the old note that arm2 showed the tree under an earlier commit id is gone. The container runs have 19 failed and 36 erroring tests on both trees, with byte-identical id lists; five of them passed in the earlier run of the same image on another host, which the fold says and links.

## openai/gpt-6.3-astra

B1. "The same restore". Accepted: "After I reinstalled the unmodified package, restoring the crafted backup again left the tag on the qube."

B2. Every reserved tag stated as observed. Accepted: the client paragraph now states only the observed case: "With the current `qvm-backup-restore` and this change, the paranoid restore of the crafted backup stops with "Request refused", and the qube it created has no data." The inference about a backup of the storage qube stays in fold 3, marked as untested.

B3. Complete container output. Accepted and fixed with the new evidence above.

NB1. Opening and grounds. Agreed, unchanged.

NB2. Paragraph 2. Accepted: "The restore exited 0 and the restored qube kept the tag. I tested only listing and creating qubes, and both worked."

NB3. Paragraph 3. Accepted: "Only dom0 may now set or remove `backup-restore-*` tags, even if policy allows another qube to do so." The non-dom0 consequence and the distinction between the tool in dom0 and qubesd's own tag stay.

NB4. Paragraph 4. Accepted: "The client should skip this prefix, as it already skips four other reserved prefixes. QubesOS/qubes-core-admin-client#543 doesn't make that change." It is not marked as a dependency.

NB5. Paragraph 5. Accepted: "The new unit test fails without the change and passes with it. The commit cherry-picks cleanly onto `release4.3`, which is affected."

NB6. Evidence placement. Agreed, unchanged.

NB7. Issue line and #1010. Agreed. The queue item keeps the order: the withdrawal of #1010 (item RESUBMIT-CODE-core-admin-w2a-1010-withdraw) and the held retitle of QubesOS/qubes-issues#11358 go out with or before this edit.

NB8. Title and disclosure. Agreed, unchanged.

## ai-gateway/gemini/gemini-4-neon

B1. "The same restore". Accepted (GPT B1).

NB1. Tense. Accepted: "under a policy that allows it".

NB2. Paragraph 4. Accepted (GPT NB4): two sentences, without "open" or "for the same issue".

NB3. "exists without its data". Accepted: "the qube it created has no data".

NB4. "the restored qube of the crafted backup". Accepted: "With a package built from `release4.3` plus this change, the qube created by the stopped restore had no such tag, and it could neither list nor create qubes."

NB5. Paragraph 5 splice. Accepted (GPT NB5).

NB6. Fold 1. Accepted: "The package is 4.3.55-1 from `current-testing`.", and the fold adds: "This run lists the qubes, and the run with the unmodified package installed again, in the last live fold, also creates one."

NB7. Fold 2. Accepted: "The package is the 4.3 branch plus this change, built with `rpmbuild` from the spec file of the repository, as the [build log](...) shows. The test file of the package differs from the commit by one comment line." I didn't add a claim about `qubes/ext/admin.py`, because the facts of the code lane don't compare the tested package with the final commit for that file.

NB8. Fold 3 pronoun. Accepted: "The log prints only the name of that qube, and the test record says the qube's tag is `backup-restore-storage`."

NB9. #1010. Kept out of the body (GPT NB7).

## Mechanical check

`style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Let only dom0 change backup-restore-* tags [sec:low]"`: 0 failures, 1 warning (S6 on the fixed-form model line, D2.1 item 5).
