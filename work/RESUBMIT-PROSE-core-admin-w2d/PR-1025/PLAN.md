# PLAN: body of QubesOS/qubes-core-admin#1025 (revision RESUBMIT-CODE-core-admin-w2d)

Writer: Claude Opus 5.5 (Fable 5.2 unavailable at lane start). Inputs: FACTS.md and the final commit 0d9fbc20
(tree 5faa4510), the proof page at tracker commit 36a89112, traces.md from the same commit.

## Problem

The PR body describes two commits and a tag-copy change that the revision dropped. It has to be written again for
the one commit that ships: disposables of a template whose creator is gone can't be created, and the two
`created-by-*` handlers now skip a creator that no longer exists.

## Options

A. Commit body as the description, plus one verification sentence and the proof link (41% of the project's PRs
   repeat the first commit's body; #972 says only "See commit message"). Shortest, but the commit body names
   `admin.vm.tag.Set` and the extensions early and says nothing about 4.3 or the policy question.
B. A new text from the fact list in the D2.1 order: what the user sees (no code names in sentence 1), cause and
   fix in behaviour terms, one "why" sentence (tags still copied, so `@tag:created-by-*` policy rules match as
   before), verification in a few sentences with the proof link, the 4.3 note, then the folds, the Fixes lines,
   the model line and the disclosure.
C. As B, with the live results as a visible table. Clear, but it doubles the visible text in a repository whose
   human PRs have a median of 37 visible words and no tables.

Choice: B. Evidence: the core-admin guide section 6 (plain paragraphs, cause and fix plus the issue line, a test
note; #915 and #834 as models; AI texts criticised as verbose on #905 and #1006), and D2.1/D2.3 of the description
skill (4.3 affected must be stated where release branches exist).

## What is visible, folded, linked or dropped

- Visible: symptom and who hits it (paranoid mode restore), the `qvm-tags` case, cause in one sentence, fix in one,
  the policy sentence, verification (stock, rebuilt, stock again; unit tests fail on main and pass), proof link,
  "4.3 is affected, the cherry-pick conflicts in the surrounding lines".
- Folded: the four runs of traces.md (before, after, stock again, unit and CI), with the KSM check and the
  package-lock block cut under a marker (D6 row 8); full logs stay on the proof page.
- Linked only: environment table, KSM state, package hashes, must-keep-working table, backport diff.
- Dropped: the PR's history (two commits, the dropped change), the client commit 5856be34fb (the maintainer wrote
  it), the unguarded GUI-qube lookup (only if asked), the stray in-memory tag on stock (doesn't change the fix).

## Trailer

Fixes lines for #8618, #9963 and #9256, as in the commit message. Model line from attribution.json (first
version: patch and verification by Claude Opus 5.5, review unknown, text by Gemini 4 Carbon and unknown) and the
code lane's records (patch and verification by Claude Fable 5.2, council critics), text by Claude Opus 5.5. Title
unchanged in kind and tag: the code lane's push.md sets it to the commit subject with `[bug:mid]`.

## Council on this plan (round 1, retrospective, 15 Dec)

The plan round ran after the first draft. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon all chose B (10 blocking
points, answered in COUNCIL/RESUBMIT-PROSE-core-admin-w2d-1025-plan/round-1/RESPONSES.md). Choice: B, with these
changes in body-next.md: the second group of users (removed management qubes), the one check covered only by a
unit test, the rebuilt package named as carrying the commit's two guards, and a model line that keeps the first
version apart from this revision. The `Fixes` lines stay: qubes-issues#9256 reports the `admin.vm.tag.Set`
failure the commit guards.
