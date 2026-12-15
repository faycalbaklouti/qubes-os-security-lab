# RESUBMIT-PROSE-core-admin-w2b-1014, round 1 (plan): answers

Author: Claude Opus 5.5. Critics that answered: GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon timed out). The first attempt of this round (14:17-14:31 UTC) ended incomplete with no valid critique during a provider outage; its summary is kept as round-1-attempt-1.

## Gemini 4 Neon

- B1 kind decision deferred: Rejected for this text, with the reason recorded as its own item. The brief binds the title tag to SEC-KIND-XFAM/final, which has no change for this PR or its issue, and an issue and its fix PRs share a tag. The kind decision belongs to the cross-family kind judge; the code lane already asked it to look again after the 14 Dec live run (code lane SUMMARY.md, "Kind and priority"), and this lane's SUMMARY.md repeats the request for the orchestrator. The text states the observed policy behaviour and names no attacker, boundary or impact, so it stays correct under either tag. If the kind judge moves the item to sec, its grounds paragraph comes with that decision, as SEC-KIND-XFAM supplied one for #1015.
- B2 Option B table: rejected. D1.3 allows one example as a table of at most three rows, and GPT 6.3 Astra asked for the same table with both settings labelled. Each row now names the disposable template and the system default, and the RPC result sits in the sentence after the table, tied to the last two rows. The visible text has no second example.
- B3 untested scope and base caveats: fixed. Visible: the build used an earlier `main` whose two changed files are identical to the base of this branch; the policy was one line of the form the GUI domain setup ships, standing in for its policy; "The test checks the tags and this one policy decision, not windows or sound." The base hash is in the run-1 fold.
- B4 affected systems too narrow: fixed. The opt-in sentence is gone; the text says when it happens (a disposable template on another GUI or audio qube, or none) and adds "With everything on dom0, as on a default installation, the extra tag names dom0."
- B5 model line: fixed. "Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5." Gemini 4 Carbon is named only once it has answered a round. The handlers are kept from the Claude Opus 5.5 commit, so both models wrote the patch; no Gemini model wrote any of the new text. `unknown` is the form the brief prescribes for the unrecorded finding.
- B6 folds: partly fixed. The set-up is merged into run 1, whose note says each run ends with the normal-use checks; summaries name what each fold shows; "unit arms" is gone; the folds were scanned for lab and host names. PROOF_URL is the token the queue format names, and the publisher replaces it. Separate raw-log links are rejected: the publisher substitutes only the README permalink, and the README links every raw file.
- NB title: out of scope for the body. push.md step 2 has the judge set the title to the commit subject plus the tag; the check above ran with that title.
- NB W9 qube vs domain: fixed where it names the thing a user configures ("GUI or audio qube"); "GUI domain" stays only for the GUI domain setup, the project's name for it.
- NB W1/W11/W12: fixed; no sentence has more than two identifiers (style-check: 0 W11 warnings).
- NB W4/S4/T6: fixed ("can match it"; present tense for behaviour, past tense in the verification).
- NB S6/S11 and spelling: fixed; no semicolons in the visible text; American spelling.
- NB set-up fold and labels: fixed (merged; unit, cherry-pick and CI have plain summaries).
- NB issue line: kept as `Fixes QubesOS/qubes-issues#11371`, before the model line and the disclosure.

## GPT 6.3 Astra

- B1 kind: Rejected for this text, with the reason recorded as its own item. The brief binds the title tag to SEC-KIND-XFAM/final, which has no change for this PR or its issue, and an issue and its fix PRs share a tag. The kind decision belongs to the cross-family kind judge; the code lane already asked it to look again after the 14 Dec live run (code lane SUMMARY.md, "Kind and priority"), and this lane's SUMMARY.md repeats the request for the orchestrator. The text states the observed policy behaviour and names no attacker, boundary or impact, so it stays correct under either tag. If the kind judge moves the item to sec, its grounds paragraph comes with that decision, as SEC-KIND-XFAM supplied one for #1015.
- B2 test limitation: fixed, as Neon B3; the text says one matching policy line was used and what the test checks.
- B3 one combined fold: fixed. Unit tests with the release4.3 cherry-pick, and CI with the full suite, are separate folds; run 1 names its base; the CI fold note states the baseline failures; run 3 is "without the commit again". Raw-log links: as Neon B6.
- NB lead: fixed in substance ("A disposable keeps the GUI and audio tags of the system default when its disposable template uses another GUI or audio qube, or none.").
- NB cause and fix: agreed; the filter entry, diff counts and history are not in the text.
- NB example and scope: fixed (both settings per row; RPC result tied to the dom0 rows; the explicit-guivm limit stays visible).
- NB release and trailer: fixed ("Qubes OS 4.3 has the same bug, and the commit cherry-picks onto `release4.3` without a conflict"; unit tests ran on both branches, the live run on a `main` build).
