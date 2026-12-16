# Plan: fix the commit names in the reply to marmarek's 4946180773 (QubesOS/qubes-gui-daemon#193)

Author: Claude Opus 5.5 (PI_MODEL claude-opus-5-5), lane REV-193-MARMAREK-A2, 2026-12-16 ~19:20 UTC.

## The hold (pre-judge, 19:13:36Z, verbatim)

> The lead sentence says 'The first commit only moved MSG_UNMAP handling into a new handle_unmap()', but the live PR now has three commits and its first, 6889d7ed (which the body just posted also calls 'the first commit'), is the override-redirect check; round-1 and round-2 cuts removed the anchoring sentence, so the reply misnames the commits marmarek will see. Lane REV-193-MARMAREK-A2 (Claude writer) should name the two new commits unambiguously (e.g. 2931bcdb and cd07eadd, or 'the two new commits: the first ... the second ...'), run one cut round on that change, and requeue; everything else checked passes.

## Facts checked live (anonymous GitHub API, 19:16Z)

- PR #193 commits, in order: 6889d7ed `xside: do not change override-redirect of a managed window`, 2931bcdb `xside: move MSG_UNMAP handling to handle_unmap()`, cd07eadd `xside: withdraw the window on MSG_UNMAP`. Head cd07eadd, tree 04b30a80.
- Review comments: 4928925920 (marmarek), 4943993662 (ours), 4946180773 (marmarek, 12:56:56Z) is the last by anyone. No issue comments. Nothing newer to answer.

## Options

1. Name the two new commits by short hash: "I added two commits. 2931bcdb only moves ... cd07eadd replaces ...". GitHub links short hashes in PR comments, so marmarek can click straight to each commit. The hashes are the commits' real, final ids (signed and pushed by the executor).
2. Describe them by position: "Of the two new commits, the first ... the second ...". No hash, but "first" still collides with the body's "the first commit" (6889d7ed).
3. Name them by subject line. Longer and repeats text he sees in the commit list.

Maintainers' preferred form: option 1. In review threads Qubes maintainers refer to commits by short hash (marmarek and ben do so routinely), and it is the only form that can't be misread against the body's numbering. Choose option 1.

## Change

Only the first paragraph changes. New text:

> I added two commits. 2931bcdb only moves the MSG_UNMAP handling into a new `handle_unmap()`. cd07eadd replaces `XUnmapWindow()` with `XWithdrawWindow()`, which unmaps the window and sends the synthetic UnmapNotify to the root window that ICCCM 4.1.4 requires.

The verb tense moves to present ("moves", "replaces"), as commits are usually described. The second paragraph, the proof link (tracker 1229df25, already published) and the disclosure stay byte for byte. The disclosure stays true: Claude Opus 5.5 makes this edit and the disclosure already lists "edits by Claude Opus 5.5".

## Rounds

- This plan: `council.py --item REV-193-MARMAREK-A2-icccm-reply-commits --round 1 --kind plan`.
- The text: one cut-only round, `council.py --item REV-193-MARMAREK-A2-icccm-reply --round 3 --kind reply` (round 3 is the last allowed; rounds 1-2 were clean). Take the cuts, restoring only a required fact a cut removes (the two hashes, the ICCCM requirement).
- style-check `--kind reply` to 0 FAIL, then update the queue item in place (new sha256, council record, models: `reply_commit_names` by anthropic/claude-opus-5-5 in this session).
