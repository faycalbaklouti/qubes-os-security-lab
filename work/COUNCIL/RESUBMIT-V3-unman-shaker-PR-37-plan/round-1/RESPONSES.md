# RESPONSES, RESUBMIT-V3-unman-shaker-PR-37-plan round 1 (plan), by Claude Opus 5.5 (author)

Critic: GPT 6.3 Astra (actual model gpt-6.3-astra). Its CHOICE is A: keep signed commit 8958e893, its title and the
reviewed tree a01e116d, and write only the body again. RESULT blocking with 3 points; all three are about the
description, none about the code. `git diff --shortstat 963a992` before and after this round:
`4 files changed, 160 insertions(+), 108 deletions(-)` (no code change).

## Blocking

1. The key table is verification material and sits in the visible text. Accepted. The three rows (SHA-256 of
   GitHub's keyring file, old and new fingerprints) move to a plain fold of their own, "Key data", below the testing
   fold (FACTS.md). The visible text keeps the keyring URL and the reason for it: both files become the files GitHub
   publishes. The round-2 reader had skimmed the same table (`RESUBMIT-V3-unman-shaker-PR-37-body/round-2/RESPONSES.md`).
2. The trace folds combine distinct runs, and the disclosure sentence is missing from the plan. Accepted for the
   folds: FACTS.md now asks for one plain fold per run, "Before: main" and "After: this branch", each with its
   commands and decisive lines. The disclosure sentence is already the last line of the round-2 body and stays; I add
   it after the writer, and it says that nothing was checked by hand.
3. The plan's wording blames expiry alone. Accepted for PLAN.md, whose cause line now names the different signer.
   The body already says it ("GitHub signs current `gh` packages with key 5612B36462313325"). While checking the logs
   for this point I found one inaccurate clause in the body: "so dnf's import also fails". dnf does import the key
   the `gpgkey` line names ("The key was successfully imported.") and then fails because that key doesn't verify the
   package ("Import of the key didn't help, wrong key?", proof `logs/dnf-stock.log` line 41). FACTS.md now says that.

## Non-blocking

1. Keep the four vendor files and the Salt import sequence: agreed, no change.
2. Keep the two packaged copies: agreed (DECISION.md item 2).
3. Reject the four C variants and promise no automatic key rotation: agreed. The text says nothing about rotation;
   DECISION.md item 3 keeps it only as an untested remark.
4. Qualify the subject-line inference: accepted. PLAN.md now says only that unman merged #21 with the contributor's
   original subject, and it records the #36 point as keeping our two PRs in one form, not as unman's preference.
5. Keep the title and `[bug:mid]`: agreed.
6. Lead with the observable failure: accepted. FACTS.md gives a lead without code names ("The qubes-doc and
   qubes-builder formulas can no longer install the GitHub CLI") and puts the state names in the traces. This also
   answers style-check's `lead` warning on the round-2 body.
7. Reuse the evidence without broadening it: agreed. The testing fold keeps the live Fedora 44 Salt runs and the
   Fedora 42, 43 and 44 containers apart and names the untested templates and the `create` and `clone` states. The
   RPM payload check (15 Dec lane log `rpm-payloads.txt`) is not claimed in the text.
8. Keep the failed Salt results next to the installed package: accepted. The after fold quotes `Result: False` and
   `Comment: The following packages failed to install/update: nodejs` next to `gh version 2.107.0` and the imported
   key (proof `logs/state-qubes-doc-patched.log` lines 64-67, 475 and 483).
9. Replace the old proof link in place, and let the facts decide the length: agreed for the link (PROOF_URL in the
   testing fold, replaced by the permalink of the new page). The limit of three to five sentences in the testing
   fold is the user's standard of 15 Dec from the brief, so it stays.

## Next

The body is written again by `prose_writer.py` from the revised FACTS.md (item `RESUBMIT-V3-unman-shaker-PR-37-r3`),
then goes through the cut-only prose round 3 (`COUNCIL/RESUBMIT-V3-unman-shaker-PR-37-body/round-3`). Point 2 applies
to #36 the same way, so its single trace fold is split into a before and an after fold and goes through its prose
round 3. The code is unchanged, so the shape round of 16 Dec on tree a01e116d stays the last review of the code.
