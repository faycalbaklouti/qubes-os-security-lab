# QubesOS/qubes-doc#1787: decision

Decision: **keep the code and the commit; write a new body.** Queue kind `pr-keep`.

Written by Claude Opus 5.5, lane RESUBMIT-V3-doc, 16 Dec 2026.

## State

- PR open, head `d7a88f06d8549fb1d0694e9b298017bcdbd75a06` (one commit, signed), base `main` `43dfee9c`, mergeable; no label, comment or review by anyone (snapshot 03:03Z, re-read before queueing).
- Tree `a21020259af9b1281331ed85d577d952d69df073`: the tree tested end to end on 14 Dec (proof README, "tested tree") and reviewed in the shape round `COUNCIL/RESUBMIT-doc-1787/round-3` (ship).
- Diff against `main`: `1 file changed, 2 insertions(+), 2 deletions(-)`, before and after this lane.

## Why the code stays

1. It is the change I would write. The bug is the two policy lines of examples 1 and 2 in "Opening a single TCP port to other network-isolated qube": their `*` argument lets the client qube reach every TCP port on localhost of the target qube. The commit makes both `+444`, the form example 3 (`+445`) and the shipped default policy's example (`qubes.ConnectTCP +22 ...`) already use. Nothing else on the page changes.
2. Owner note (C1.2). Owner: the two policy lines. Existing form reused: example 3's `+445` line on the same page. Sibling places: no other page of qubes-doc gives a `qubes.ConnectTCP` policy line (`gui-domain.rst` links to this section). Places changed: the two lines.
3. One place per idea (C3.7): `qubes.ConnectTCP` policy lines on the page: 3 on `main`, 3 on the head; two of them changed.
4. Who wrote it. Claude Fable 5.2, lane RESUBMIT-CODE-doc, in its own checkout from `main` (transcript `/srv/lanes/RESUBMIT-CODE-doc/out.jsonl` on aws2, record 30775; 279 of 279 assistant records `claude-fable-5-2`). The same two lines were first written by Claude Opus 5.5 in lane EXP-U28 (RESUBMIT-ATTRIB). No Gemini or GPT model wrote any line of it.
5. The 15 Dec rules for code. qubes-doc has no tests; its CI is the Read the Docs build with warnings as errors. The one commit builds with 0 warnings (proof `logs/sphinx-build.txt`, tree `a2102025`), so there is nothing to split. The commit message passes `style-check --kind commit-msg` (0 failures, 0 warnings), has no trailer, and the identity is ours.
6. A commit split alone isn't needed and the tree is unchanged, so the end-to-end proof of 14 Dec still holds and is not run again.

## What changes

Only the PR body: the one on the PR has 282 visible words, visible testing narration and five folds with the full logs (the pre-15 Dec form). The new body is written by `prose_writer.py` from `FACTS.md`, goes through one cut-only prose round, and ends with the one-sentence disclosure. The title stays `Limit qubes.ConnectTCP examples to one port [sec:low]` (the commit subject plus the tag).

## Kind

`[sec:low]` stays. Grounds: a compromised client qube, which controls only its own qrexec calls, reaches services in the target qube beyond the one port the user meant to open, through the dom0 qrexec policy. Precondition: the user followed the recipe, and the target qube runs a second service on localhost (the stock Fedora 44 app qube ran none). Shown on Qubes OS 4.3.2: a service on port 8443, named in no rule, answered. Judged `sec:low` on 14 Dec by EXP-U28-ver (Claude Fable 5.2) and confirmed by EXP-U28-DOC-GEMINI-REVIEW (Gemini 4 Neon); nothing since changes the grounds.

## Left out

The wording nits on the page (`unstrusted`, `10044` against `10444`, the prompt `[user@untrusted #]$`) stay in RESUBMIT-CODE-doc's tracker notes; they are not this problem. The `r4.3` branch has the same file, but doc maintainers handle backports themselves (doc-style.md section 1), and that check isn't on the proof page, so the body doesn't mention it.
