# PLAN: body of QubesOS/qubes-core-admin#1026 (revision RESUBMIT-CODE-core-admin-w2d)

Writer: Claude Opus 5.5 (Fable 5.2 unavailable at lane start). Inputs: FACTS.md and the final commits e0c455bb
(policy) and 40d5aff1 (test), tree 5adf7411, the proof page at tracker commit f8afe7f9, traces.md from the same
commit.

## Problem

The PR body describes seven policy lines, of which the revision keeps two, and has no test. It has to be written
again for the two commits that ship: a paranoid mode restore aborts when a template is missing, and the policy now
lets the restore disposable read the two global defaults it asks for.

## Options

A. The policy commit's body as the description, plus verification and the proof link. Short and close to the
   repository's habit, but it says nothing about the second commit, 4.3 or the named-disposable limit.
B. A new text from the fact list in the D2.1 order: the symptom without option names in sentence 1, who hits it
   (backup of app qubes restored on a new install), cause and fix in behaviour terms, why it is safe (the
   disposable can already list every qube; other global properties stay refused), the one limit a reviewer would
   otherwise assume away (a named disposable is still skipped in paranoid mode), verification, the cost of the new
   integration test for openQA, and the 4.3 note explaining the two commits.
C. As B with the restore results as a visible table.

Choice: B. Evidence: the core-admin guide sections 6 and 7 (plain paragraphs, a test note; marmarek asks for tests
and reads the cherry-pick note because he backports with `-x`), D2.3 (a behaviour a reviewer would assume was
fixed but isn't, stated once). The test's runtime is a cost the maintainers carry in openQA, so it is stated.

## What is visible, folded, linked or dropped

- Visible: symptom, the two options not helping, one example of who hits it, cause, the two rules, why they are
  safe, the named-disposable limit, verification (stock, rebuilt, stock again; integration test fails, passes;
  other global properties still refused), the test's cost, the 4.3 note, the proof link.
- Folded: the six runs of traces.md, with the KSM check and the package-lock block cut under a marker (D6 row 8).
- Linked only: the environment, the probe table, the reporter's list of rules and why the others aren't needed,
  the policy evaluation for 14 calls, the `test_000` timeout.
- Dropped: the first version's four other rules and #1033/#11414 (PR history), "Requires" (no companion PR).

## Trailer

`Fixes QubesOS/qubes-issues#8481`. Model line from attribution.json (first version: patch and verification by
Claude Opus 5.5, review unknown, text by Gemini 4 Carbon and unknown) and the code lane's records (patch and
verification by Claude Fable 5.2, the two rule lines unchanged from the first version; council critics), text by
Claude Opus 5.5. Kind and tag unchanged (`[bug:mid]`); push.md sets the title to the policy commit's subject. The
issue's `P: major` label is the priority judge's question, not this text's.
