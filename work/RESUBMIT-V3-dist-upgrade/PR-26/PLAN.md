# PR 26: plan for the text (16 Dec 2026)

The code plan is the earlier lane's `RESUBMIT-CODE-dist-upgrade/PR-26/PLAN.md`; the code is kept (DECISION.md). This file covers the PR body and title, planned in FACTS.md (placement hints V, T, F, P, X) before the writer ran.

Problem: the body on the PR describes the first head (an import in stage 3 as well, the old title) in 629 visible words with a table and a heading. It has to describe the branch as it is now and meet the 15 Dec standards.

## Options

1. The commit body and the trailer only, as marmarek's own PRs do. Shortest, but a `sec` item has to state its grounds first (D4.1), and the stage 3 question has to reach the maintainer.
2. Security grounds, cause and change in short paragraphs, the one behaviour change, the one limit, one direct question, then the bold Testing and verification fold and one fold of decisive lines. Chosen.
3. Option 2 with a before/after table in the visible text. Rejected: results belong in the fold (marmarek, 15 Dec: testing info "should not be mixed with the actual description").

## Maintainers' preference, with evidence

- Descriptions here are short and the reason lives in the commit: guide section 6 (median 13 visible words, contributors 22 to 54), #25 and #22 by marmarek.
- One-commit PR: title = commit subject plus the tag (D2.1).
- So option 2, as short as the required facts allow; the cut-only round trims it.

## Writer and examples

`prose_writer.py` (clean context: writer card, FACTS.md, final.diff) with three bodies that marmarek wrote and merged here: #25 ("Hide confusing 'Script done' message"), #22 ("Make preset-all failure non-fatal"), #23 ("Several fixes for dist-upgrade").

## Lane edits before the cut round (mechanical, each with its reason)

1. "The qubes at risk are the ones stage 5 keeps running" became "The qubes that can do this are ...": those qubes are the possible attackers, not the ones at risk.
2. "I upgraded ... with the official 4.2.5-1, and stage 5 added" became "... 4.2.5-1 and observed that stage 5 added": style-check FAIL `security-grounds` (what was shown) without a word that marks the observation.
3. The QSB-078 link moved from its own line into its first mention, and `Related to QubesOS/qubes-issues#9421` moved below the folds: the 15 Dec standard puts the issue line and the disclosure last.
4. The proof link became `PROOF_URL`: the proof page is republished with this lane's steps in its model list.
5. The disclosure sentence added last, from the lane records.
