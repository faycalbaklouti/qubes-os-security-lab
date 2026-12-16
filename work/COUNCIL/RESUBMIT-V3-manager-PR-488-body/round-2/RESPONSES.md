# Responses, RESUBMIT-V3-manager-PR-488-body round 2 (plan), by Claude Opus 5.5

Critic: GPT 6.3 Astra, 5 blocking and 11 non-blocking points. Revised draft: lane PR-488/body-cut2-draft.md (style-check 0 FAIL, 0 WARN, 211 visible words; round 1 text 257).

## Blocking
1. Lead with the consequence: fixed. The first sentence is now "A compromised UpdateVM or backup qube can make dom0 decode an image of its choice, SVG and PDF included."
2. Precondition: fixed. "The user only has to select an available template, or a template installation, backup or restore has to fail, which the qube can cause."
3. Test narration in the lead: fixed. The lead keeps the effect in one sentence ("I reproduced a crash of the Template Manager on Qubes OS 4.3.2 with an SVG from the Qt test suite"; style-check needs a verb like "reproduced" for "what was shown"). "I did not try to run code in dom0" moved to the fold's untested list.
4. Live build versus reviewed tree: fixed with one sentence in the fold: "The live build also escaped the template-list error box, which this branch no longer touches; that box showed plain text in all three runs." (FACTS.md; the live record shows that box as text in all three runs.)
5. Separate folds for the passing unit run and normal use: rejected. The 15 Dec standard (user's choice "Decisive lines only") keeps the folds to the few lines that prove before and after; the passing runs and full logs stay on the proof page, which the fold links. The fold states the passing result in words. The pre-judge asked for a shorter text, not more material.

## Non-blocking
- Plan says "six callers" and names d9ac6b06: accepted as a plan correction. After the shape review the helper has five escaping sites plus the separate plain installation output; d9ac6b06 is superseded by 7373e724. Code unchanged.
- Heavy subjects: the SVG subject is gone ("I reproduced a crash ... with an SVG from the Qt test suite"); the dialog subject stays as an INFO, because it names the three places plainly.
- Ambiguous "its" and the decode sentence: fixed ("the Qt image plugins decode an `<img>` tag with a `data:` URL").
- Implementation before purpose: fixed ("The dialogs now escape the markup, so Qt shows the text as sent."); the pre-wrap span is left to the diff.
- Long testing sentences: split. The fold now has five sentences (setup, result, live-build note, normal use, CI and untested scope).
- Normal-use exceptions: kept in one sentence with "except"; the old-package detail is cut to "which only the fix shows as sent".
- Mixed limitations: the untested items are one list at the end of the fold, each with its reason.
- Screenshot placement: the plan line is corrected; the before/after pair stays embedded in the fold.
- #451 note: moved below the folds, just above the disclosure.
- "tested it in CI": fixed in the disclosure ("ran the CI test commands").
- Numeric target: accepted, it is only a guide.
