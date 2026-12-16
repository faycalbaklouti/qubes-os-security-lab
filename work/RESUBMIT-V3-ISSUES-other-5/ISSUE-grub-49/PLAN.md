# PLAN (author: Claude Opus 5.5)

## Problem
The live body mixes two problems, a 4-line run table, three folds of harness output and test narration in the visible text (about 900 words). A TrenchBoot maintainer needs: what breaks when GRUB loads a malformed Multiboot ELF, where in the code, and where the patch is.

## Options for the text
A. One problem: drop the slrt.c item (already fixed on tb-dev by d1abbef) and retitle to the multiboot symptom. Short, D3.8-clean, but silently loses a real bug on grub-sl-2.12-v16, a branch that may still ship.
B. Main problem first (multiboot overflow, steps, expected/actual, cause permalink, patch links, grub-devel link), one closing sentence for the v16-only slrt.c item with its fix commit; retitle to the multiboot symptom; one fold with the four decisive run lines; full logs on the proof page.
C. Keep both items equal and the current title; trim folds only. Keeps scope but stays two issues in one and the title stays code-shaped.

## What the maintainers prefer
TrenchBoot issues by maintainers (grub#11, landing-zone#32, #35) are 50-110 words, one topic each, plain paragraphs, no folds. No TrenchBoot maintainer has commented here. GRUB-KIND-REJUDGE (14 Dec) kept bug:low; the tag stays.

## Choice
B. The slrt.c sentence costs one line and keeps the record of a v16 bug; the title names the main symptom.

## Decision after round 1
Option A: only the Multiboot ELF overwrite (both cases). The slrt.c v16 item is dropped from the body and stays on the proof page. Closest example: grub#11 (one behaviour).
