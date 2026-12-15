# Plan: new body for QubesOS/qubes-anaconda#43

Author of the text: Claude Opus 5.5 (writer gate: Fable 5.2 unavailable at the start of this lane). Sources: `RESUBMIT-CODE-anaconda/PR-43/FACTS.md`, the final commit 6f2df22 (tree 0b28108a) with its patch 0048, the published proof (tracker 928310e), `RESUBMIT-ATTRIB/attribution.json`, the comments on QubesOS/qubes-issues#11406.

## Problem

The body on GitHub describes the 12 Dec runs and says their hook scripts came from a built RPM, while they came from the patched source tree. Our issue text on QubesOS/qubes-issues#11406 says the `QUBES_OEM` entry is unaffected, which the 14 Dec boots disprove for the driver-update half. The new text has to give the grounds, the cause, the change and the 14 Dec proof briefly, with the full traces folded.

## Facts placed (V visible, F fold, P proof page, X dropped)

- V: symptom (kickstart and driver updates from any attached OEMDRV volume, no boot option, nothing in the menu); grounds (a qube that can write a USB drive controls its label and files; both run as root in the installer; drive connected at boot with a default entry, nothing typed; rare event, default behaviour; driver-update half also on the OEM entry; what was shown and on what, with the drive prepared outside a qube); cause (two upstream dracut rules, driver-update tool doesn't check signatures); change (patch 0048 deletes both rules); why both (marmarek's comment, linked; Qubes has its own visible OEM entry); the one behaviour change beyond the fix (lost 5-second disk wait); verification sentence + 3-row table + proof link; what keeps working in one sentence; one limitation (boots stop at the console: no real hardware, no install to the end). Trailers after the folds: `Fixes QubesOS/qubes-issues#11406`, the model line, `Written with AI assistance.`
- F: the five folds of `traces.md` exactly as published (before, before from `main`, after, the other 12 boots, CI build).
- P: the 15-boot table, marker counts, KVM parameters, initrd overlay method, shellcheck SC2154 note, build deviations from CI, `release4.3` numbering.
- X: lab details, KSM, the 12 Dec runs, the PR's history, the rewrite of the hunks (it is in the model line only).

## Options

1. Minimal (about 100 visible words): first sentence, grounds, "see the patch description", verification sentence with link, folds, `Fixes`. Close to the repository's median; maintainers point to the patch description (`#28`). Risk: the reviewer doesn't see why both rules go or what keeps working without opening the patch.
2. Medium (about 220 visible words): option 1 plus the cause, why both rules, the lost disk wait, the 3-row table, one sentence on what keeps working and one limitation.
3. Full (about 450 visible words): every row of the 15-boot table and every check visible, as in the current body (467 visible words). Flagged by the repository guide (section 6 counterexamples, section 8 Avoid).

## Maintainers' preference, with evidence

- Repository guide `qubes-anaconda.md` section 6: median 13 visible words; external contributors median 91; maintainers defer to the patch description (`#28`). Section 8 (Avoid): "Writing 400+ word PR essays when the patch commit message already explains the change."
- marmarek on QubesOS/qubes-issues#11406, 12 Dec 19:03 UTC: "Ok, we can disable OEMDRV as an extra hardening". Quote it word for word and link it; it is the maintainer's decision this PR implements.
- The user's rules: security grounds first, full traces folded, model line, `Written with AI assistance.` last.

## Choice

Option 2, as short as the grounds allow: plain paragraphs, the 3-row table, the five folds unchanged, then `Fixes QubesOS/qubes-issues#11406` (the outer commit has the same line), the model line and the disclosure. No title file: the kind stays `sec`; push.md step 6 already sets the title to the commit subject plus the tag.

## Model line (sources in the queue item's `model_line_sources`)

`Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon and Claude Fable 5.2, patch by Gemini 4 Carbon and Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.` Review: Claude Opus 5.5 (12 Dec judge, code council), GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (code council rounds and this prose council).

The patch names both models because the 14 Dec rewrite came out byte-identical to the first version (FACTS.md section 10, the proof README's model line).

## Decision after council round 1 (plan)

Answers in `round-1/RESPONSES.md`. Option 2, trimmed further: plain paragraphs and no table (Gemini 4 Neon and Carbon; 0 of 35 merged qubes-anaconda PRs use a table, and its first two rows were identical). The grounds sit in the first two paragraphs with the attacker named as a compromised qube, dom0 as the boundary, the precondition and its frequency, and what was shown. No verbatim quote: one link to marmarek's comment behind "agreed on the issue". One visible limitation (the boots stopped at the installer console). One clause on `release4.3`, checked on the audited clone. The model line names every model. Exact title for the checker: `Do not auto-load kickstart or driver updates from OEMDRV [sec:mid]`, the same tag as QubesOS/qubes-issues#11406.
