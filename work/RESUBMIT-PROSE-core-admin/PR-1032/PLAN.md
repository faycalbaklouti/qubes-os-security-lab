# PLAN: description of QubesOS/qubes-core-admin#1032 (lane RESUBMIT-PROSE-core-admin)

Written 15 Dec 2026 by Claude Opus 5.5 (the model this lane runs on), before any text.

## Problem

The PR's body describes the earlier head; the code lane replaced it with commit db5f38c6 (tree a9842ffc): backup-restore- joins the tag prefixes only dom0 may change. A paranoid restore of a crafted backup can leave a restored qube with backup-restore-mgmt, which grants restore-only Admin API rights. The change has a limit that decides the merge: with today's client such a backup no longer restores in paranoid mode.

## What goes where

Visible: the symptom (no code names: after a paranoid restore of a crafted backup a restored qube can keep a tag that lets it list all qubes and create new ones); "Security grounds:" (an attacker who gives the user a crafted backup controls each qube's tag list; the restored qube gains Admin API rights no restored qube should have; precondition: a restore with --paranoid-mode, which is opt-in and rare, so the priority is low; shown live with the signed 4.3.55-1: restore exit 0, the restored qube kept the tag, listed all qubes and created one; the backup came from a qube that carried the tag, so the unmodified restore code set it); cause (the restore disposable may tag the qubes it restores and nothing stops it from setting the restore tags); change (only dom0 may set or remove backup-restore-* tags; dom0's restore and qubesd's own backup-restore-in-progress still work); the merge-deciding limit (with the current client a paranoid restore of such a backup stops with "Request refused" at that tag, the restored qube exists without its data; the client must skip this prefix as it skips the other four, and QubesOS/qubes-core-admin-client#543 doesn't); one clause on a paranoid restore started from a qube other than dom0, now refused even where local policy allows it (default policy already refuses it earlier); one clause on QubesOS/qubes-core-admin#1010, as posted (its withdrawal is queued; the clause stays true either way); verification with the proof link; then the bare line QubesOS/qubes-issues#11358 (no Fixes: the issue's restore now fails instead of succeeding).

Folded: the tag calls in the three arms, the tagged paranoid restore in the three arms, what the restored qube could do, the four journal lines that show why the tagged restore stops, the ordinary paranoid restore with the change, unit arms and CI.

Left out: the GUI-domain case of the earlier proof (marmarek answered on qubes-issues#11323 that the shipped GUI domain already has full control), the unusable first attempt of the third arm, lab and lane names.

Size target: 170 to 200 visible words.

## Model line

finding by Claude Opus 5.5 and Gemini 4 Neon (attribution.json); verification by Gemini 4 Neon and Claude Fable 5.2 (attribution.json, earlier verification) and Claude Opus 5.5 and Claude Fable 5.2 (this revision's runs, FACTS.md); patch by Claude Fable 5.2 and Claude Opus 5.5 (Fable wrote the test and the message; the one changed line of qubes/ext/admin.py is the line Opus wrote for the first head, FACTS.md; attribution.json credits the PR's earlier head to Gemini 4 Neon and Claude Fable 5.2, whose test lines are replaced); review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (code council) plus this text's critics; text by Claude Opus 5.5.

## Shared choices (all four PRs of this lane)

Reader: marmarek, who merges every core-admin PR, and ben-grande. Both read the commit message first; the description adds verification and disclosure (qubes-description-quality D2.8). The repository guide (qubes-code-quality references/repos/qubes-core-admin.md, section 6) measures human PR bodies at a median of 37 visible words, other contributors 61, and gives ours a reference of about 90 typical and 180 long. Its section 7 quotes the two complaints that matter here: AI "tends to generate very verbose descriptions" (#905) and "write the PR description and commit messages instead of making AI do it" (#1006).

Text options:
- A. Reuse the commit body, add the security grounds and one verification sentence, then the folds. The project does this often (41% of norm PRs repeat the commit body; #972 says only "See commit message"). Against it: the commit bodies name code (vif, default_netvm, PROTECTED_TAG_PREFIXES-like terms), and a sec item must open with the user-visible effect and the four grounds (D2.1, D4.1, the user's rule of 14 Dec).
- B. A new text in the D2.1 order, written from FACTS.md and the final diff: what the user sees (no code names), the security grounds, cause and change in one or two sentences, the one limit, one verification sentence with the proof link, then the folds and the trailer. Sentences stay consistent with the commit message, so the two never disagree.
- C. A pointer text: "See commit message", the grounds, the proof link, everything else folded. Shortest, but it fails the 30-second test from the visible text alone (D6 row 14).

Choice: B. Evidence: the guide's good examples are cause, consequence and fix in a few sentences (#915, 55 words; #834, 59 words, with a reproducer); the user's rules require the four grounds in the first lines and the folded traces; maintainers object to length and repetition, not to a short explanation.

Fold options:
- F1. Paste the complete raw logs of each arm.
- F2. One fold per run (signed package, with the change, signed package again, the regression list, unit tests and CI), each quoting the decisive log sections verbatim, with [...] where lines are left out, plus the raw-log links.
- F3. Only the proof README's table and the link.
Choice: F2. The raw logs carry lane-derived build tags and helper names (D6 row 8 forbids internal vocabulary in folds too) and, for some runs, error lines of a helper counter that a script failed to create, which would mislead a reviewer. F3 drops the traces the user asked to keep ("Keep folded traces"). The complete logs stay one click away on the proof page.

Title: none of these PRs changes its kind tag (no entry for them or their issues in SEC-KIND-XFAM/final; the issue 11358 entry confirms [sec:low], which #1032 already carries). So this lane writes no title.txt; the judge sets the title from the code lane's push.md (the new commit subject plus the unchanged tag).

Model line: earlier steps from RESUBMIT-ATTRIB/attribution.json; this revision's steps from the code lane's FACTS.md and council records; text by Claude Opus 5.5, the model this lane actually runs on (the writer gate moved it from Fable 5.2; AGENTS.md rule of 15 Dec says to name the model actually used).

Question for the critics: from the visible text alone, can a maintainer say in 30 seconds what breaks, why this fix and how it was verified? Is anything visible that belongs in a fold or nowhere, or anything missing that a maintainer would ask first?


## Decision after round 1 (15 Dec 2026, Claude Opus 5.5)

Option B, as all three valid critics chose. The commit body names the tag and the policy file in its first paragraph and has no security grounds, verification or limit, so A doesn't fit; C fails the 30-second test.

Correction to the title paragraph above: SEC-KIND-XFAM/final has an entry for QubesOS/qubes-issues#11358 (retitle `[bug:mid]` to `[sec:low]`, held until client PR #543 is updated). #1032 already carries `[sec:low]`, so no title.txt; the issue's retitle has to go out with or before this body edit, and the queue item says so.

Folds: one per run with the complete published log, byte for byte from tracker commit b03a0aef: signed package, with the change (plus the journal lines), the ordinary restore with the change, the signed package again (where the qube creation ran), unit tests and CI.

Visible: the symptom; the grounds with the shown effect limited to listing and creating qubes; the change in behaviour terms, covering any qube other than dom0; verification; the one limitation (the client's restore stops, also probably for a qube that kept `backup-restore-storage` from an earlier paranoid restore; the client has to skip the prefix; #543 doesn't); the proof link. The #1010 clause is dropped: its withdrawal is a separate queue item that should go out first.

No size target. Reference sizes, information only: guide section 6 about 60 typical and long past 120; `style-check` prints 90 and 180 from repo_style.json. Answers: COUNCIL/RESUBMIT-PROSE-core-admin-1032/round-1/RESPONSES.md.
