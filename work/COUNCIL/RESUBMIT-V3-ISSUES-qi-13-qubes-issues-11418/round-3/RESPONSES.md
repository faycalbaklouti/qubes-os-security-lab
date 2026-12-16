# Responses to round 3 (prose), RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11418 (claude-opus-5-5, 16 Dec 2026)

Result: clean (GPT 6.3 Astra cut and reader, 0 open points). body.md is the cut text with the two word changes below.

## Cuts
All 8 cuts taken. No fact was restored.

## Changes after the cut (one line each)
- "changes its Whonix or Kicksecure tags and policy immediately, but the old template stays active until reboot." -> "changes its Whonix or Kicksecure tags, and so the policy that applies to it, immediately. But the old template stays active until reboot.": the cut said the policy changes. The policy files don't change; which rules match the qube does (round 1 non-blocking point 2). Same meaning as round 2's sentence.
- "The extensions' `property-set:template` handlers" -> "The `property-set:template` handlers of the extensions": no possessive on a program name (W12). Meaning unchanged.

## Reader answer 6 (skimmed sentences)
- "QubesOS/qubes-core-admin-addon-whonix#31 made the extension follow the active template.": kept. It is the design source for the Whonix part of Expected (D3.6).
- "Related: #11372 covers a different path for preloaded disposables.": kept; it is the related-issue pointer (D3.7).
- Disclosure sentence: kept, always stays.

## Reader answer 5 (what a reviewer would check)
Questions about the fix in core-admin and its effect on other extensions belong to QubesOS/qubes-core-admin#1041. The proof page linked from the issue lists the cases the run covered. No sentence added.

## Style check after the changes
`style-check --kind issue --repo QubesOS/qubes-issues --title "Whonix and Kicksecure tags change before a new template takes effect [bug:low]" body.md`: 0 failures, 0 warnings.
