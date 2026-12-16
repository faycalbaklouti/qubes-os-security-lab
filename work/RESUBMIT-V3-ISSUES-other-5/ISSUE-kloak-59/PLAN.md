# PLAN (author: Claude Opus 5.5)

## Problem
The body frames an untrusted process injecting LD_PRELOAD, links an internal patch path and holds three long folds with lab paths, while our open PR #60 explains and proves the fix and the item is bug:low.

## Options for the text
A. Short pointer: what goes wrong (newline becomes an extra line in the root service's EnvironmentFile), where it applies (VT Wayland desktops, not Qubes), the AppArmor limit, one fold with the before/after lines, "#60 fixes this", proof link; retitle to the symptom.
B. Full report with steps/expected/actual (kloak#13 style headings) plus the pointer to #60.
C. Keep the title and the LD_PRELOAD framing, trim the folds only.

## What the maintainers prefer
kloak issues by others that the maintainer answered (#13, #34, #35) are 150-170 words, sometimes with short headings, focused on one behaviour with the code line. Option B fits that size if kept short; option A is shorter. The tag is bug:low, so no attacker framing (D4.9).

## Choice
A, with a pasteable step line inside it, since kloak reports usually give the trigger.

## Decision after round 1
Option A with short trigger, one fold, scope corrections.
