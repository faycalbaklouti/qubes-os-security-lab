# PREJUDGE-20261216-0708-2: summary

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`) for every assistant message of this session, with no refusal fallback. I wrote none of the judged code or text and edited none of it. Verdicts are in `JUDGE-QUEUE/verdicts/<id>.json`, with copies and the generator in `verdicts-copy/`. Every style-check output is in `style-check/`.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, 2026-12-16T07:11Z.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-app-yubikey-PR-25 (pr-keep, body only) | post | Code unchanged (429312e, tree 3e48ad9f, shape ship). Body = clean round-2 cut text + 4 recorded post-cut changes + proof-link repoint. Fold lines are in traces.md. | pr-body 0 FAIL / 0 WARN. commit-msg 0 FAIL / 1 WARN (prefix). shape 0 / 0 |
| RESUBMIT-V3-builder-gentoo-PR-15 (pr-revision + reply) | post | Claude commit b13bab7 (tree b6937a1, shape round 2 ship) replaces the Gemini head. Body = cut + 2 restored security grounds + 1 deletion. Reply = cut text byte for byte; it answers DemiMarie's Sequoia question. | pr-body 0 FAIL / 2 WARN (W12, W11). reply 0 / 1 (W11). commit-msg 0 / 0. shape 0 / 0 |
| RESUBMIT-V3-codewhitesec-qubes-keepass-PR-14 (pr-revision) | post | Same tree b6f631db as the real-hardware run, new commit in a readable Claude transcript, shape round 3 ship. Body = round-2 cut text + permalink. | pr-body 0 / 0. commit-msg 0 / 0. shape 0 / 0 |
| RESUBMIT-V3-core-admin-client-2-PR-543 (pr-revision) | hold | The linked proof README (tracker 135db2a) shows `/bin/sh: 1: %h: not found` and a commit list without hashes. Everything else passed. | pr-body 0 FAIL / 1 WARN (S6 disclosure). commit-msg 0 / 1 (prefix), 0 / 0. shape 0 / 0 |
| RESUBMIT-V3-core-admin-client-2-PR-544 (pr-revision) | hold | Same proof README defect. Everything else passed. | pr-body 0 / 1 (S6 disclosure). commit-msg 0 / 0 x3. shape 0 / 0 |
| RESUBMIT-V3-core-admin-client-2-PR-545 (pr-revision) | hold | Same proof README defect. Everything else passed. | pr-body 0 / 1 (S6 disclosure). commit-msg 0 / 1 (prefix), 0 / 0. shape 0 / 1 (old-tests: the extended import line) |

## WARN answers

- Yubikey commit prefix: the maintainer's own subjects use `rpm:` and `ci:`. The commit is already signed, so a reword would need a force push with nothing gained for the reader.
- Gentoo body W12: "root's GnuPG home" and "Ubuntu's" both state the precondition. Gentoo body W11: `GENTOO_DISTFILES`, `.asc` and `.DIGESTS` are what a mirror operator needs to know. Reply W11: `sqv`, `keys/` and `sequoia-sqv` are what a switch would touch.
- core-admin-client S6: the disclosure has to be one sentence by rule. The prefixes `backup:` and `backup/restore:` are used by merged commits on these files. The 545 old-tests WARN is the one import line extended in the test module.

## To unblock the three holds

Lane RESUBMIT-V3-core-admin-client-2 (Claude) restores the short hashes and removes the `/bin/sh: 1: %h: not found` line. The line is in all four of its `proof-for-publish/QubesOS__qubes-core-admin-client__{543,544,545,547}-rework/README.md` files; 547 is not one of my items but has the same defect. The publisher then republishes them, models_step.py repoints the proof links, and the items are judged again. Nothing else in these items needs to change.

## What I checked myself

- Every bundle head's tree equals `tree_hash`. Each final shape round reviewed exactly the changed lines that ship. All authors and committers are faycalbaklouti noreply, with no trailers.
- I ran the targeted unit tests on every commit of 543/544/545 in a local venv, plus the head with the fix reverted. 543 test_060 and 545 test_030/031 fail without the fix and pass with it. 544 test_043 does the same; its test_013/071 errors also occur on main (no X display).
- Transcripts on aws2 were Claude Opus 5.5 only: yubikey 265, gentoo 950, keepass 300 and core-admin-client-2 1395 assistant messages. prose_writer logs show Fable 5.1 or Opus 5.5 only. No lane depends on lanes4.
- Final read: GITHUB-SNAPSHOT 2026-12-16T07:20:38Z, `git ls-remote` and the PR web pages at 07:24Z. All six PRs are open with unchanged heads and no new activity. The anonymous API quota was used up (0 of 60 left), so no API read was made at the end.
- Duplicates: the open-PR pages of the four repositories and docs/submissions.md show no other PR for these fixes.

## Follow-ups for the orchestrator

- After 545 is pushed, QubesOS/qubes-issues#11383 and #11401 still name #545 as their fix (lane note).
- Yubikey: post-cut change 4 (two testing sentences joined) cites a "three to five sentences" rule that exists in none of the rules or skills. I accepted it because no fact or meaning changed; the lane should not repeat it.

## Model record (this lane)

| Step | Model |
|---|---|
| Reading, checks, test runs, verdicts, this summary | Claude Opus 5.5 |
