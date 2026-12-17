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
