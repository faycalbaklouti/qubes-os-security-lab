# PLAN: QubesOS/qubes-issues#11413 body rewrite

Author of this plan: Claude Opus 5.5 (lane SG-D3-D6-BODIES-FACTS). Text: prose_writer.py, which ran on Claude Opus 5.5.

## Problem

The live body (16,273 characters, last changed 14 Dec) has four long trace folds with full LVM listings, and it doesn't mention the install-time fix another contributor proposed on 16 Dec (QubesOS/qubes-anaconda-addon#31). It also predates the 15 and 16 Dec standard: testing information kept apart from the visible text, decisive lines only, and the one-sentence disclosure.

## Options

A. Keep the body and add one line that points to #31. This is the smallest edit, but the issue stays four folds long, and D2.9 says to regenerate a text, not append to it.

B. Rewrite from the fact sheet (work/ISSUE-11413/FACTS.md, the 16 Dec facts plus #31). The Brief summary opens with the four security grounds and says plainly that only a denial of service on the added pool was shown. The steps are numbered, and Expected and Actual take one line each. Additional information lists the cause, the workaround, #31 as the proposed fix (not claimed as tested) and the related dist-upgrade PR. The decisive lines and the proof link go into one bold Testing and verification fold.

C. Shrink the issue to a pointer to #31 (D3.1: when a PR exists, the PR carries the explanation). But #31 is another contributor's PR. It has no reproduction and no security grounds, and we didn't test it, so the issue has to keep both.

## Trade-offs

A changes the least text but keeps the verification narration and listings that maintainers asked to keep out of view. B replaces the whole body, which is safe because nobody has commented on or quoted the issue (0 comments in the 01:39Z snapshot). C would make the issue depend on a PR we can't vouch for.

## Maintainers' preference (evidence)

- marmarek, status room, 15 Dec: descriptions are a concise what-and-why for the package maintainer, and testing information "should not be mixed with the actual description".
- The qubes-issues bug template: exactly the six headings (qubes-description-quality references/templates.md).
- The user, 15 Dec: "Decisive lines only" in folds, with the full logs on the proof page.
- The kind and priority `[sec:low]` come from the earlier kind and priority judges, so the title stays as it is.

## Choice

B. The proof page stays the 670b137 permalink, which has not changed since 13 Dec.

## Hold fix 1 (17 Dec, pre-judge hold of 03:01Z)

Author: Claude Opus 5.5 (this lane). The judge raised two points.

1. Step 5 says "or create another qube in that pool" as if creating fails on its own. The proof page says otherwise: "the first start after the qube's second write still worked ... and every later operation failed" (README at 670b137, line 43). Every logged create ran after a start.
   - Option A: drop the create/resize clause from step 5 and keep Actual as it is. Actual would still list create and resize with no step that triggers them.
   - Option B: make step 5 say that the first start still works, then start again and try to create or resize a qube. Actual says the failures begin at that second start. This matches the proof page and keeps all three observed failures.
   - Choice: B. Maintainers want steps that reproduce exactly what Actual claims (bug template, "Steps to reproduce"). The Brief summary's "until the compromised qube stops" stays, because recovery was shown.
2. The proof page has no per-step model list for #11413. models_step.py (tracker ops/tools) writes that section from the item's `models` record, pushes it through gate_push and repoints both proof links in body.md and body_sha256 by itself. This lane has no publish rights and is told not to publish model lists. So the body keeps the 670b137 links, the item's `models` record gets one key per step (this hold fix included), and its notes ask the pipeline to run `models_step.py SG-D3-D6-BODIES-FACTS-qubes-issues-11413` before the pre-judge. That is a mechanical link fill a judge checks by hash (council skill 5b).

Nothing else changes. The title stays and goes into the cut round as its own file. Council: plan round 1 and cut-only round 2 under item SG-D3-D6-BODIES-FACTS-11413-holdfix1.
