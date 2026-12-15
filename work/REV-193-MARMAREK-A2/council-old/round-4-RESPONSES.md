# REV-193-MARMAREK round 4 (shape): responses

Written by lane REV-193-MARMAREK-A2 (Claude Opus 5.5) on 15 Dec after lane REV-193-MARMAREK moved here; the round itself and its tree are the old lane's.

Result: clean (3 valid critiques, 0 blocking points, `ship` from GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon) on commit 756687c8, tree 1310f3d931f58919048412c6a993e728455a8cf7. Diff size before and after this round: 2 files, 27 insertions, 5 deletions (unchanged; no point changed the tree).

## GPT 6.3 Astra

N1. Smallest fix, the diff does only that: noted, no change.
N2. State ownership, keep both fields: kept.
N3. Existing helpers searched (`XMapWindow`, `XNextRequest`, serial comparisons, `local_frame_winid`, `validate_override_redirect`); the docked-window map at `:2954` stays outside the helper: kept.
N4. The comment above the serial check (`xside.c:2822`) repeats the helper comment and could go: rejected. The helper comment says when the flag is set; this one-line comment says why the serial is compared where the comparison is made. Gemini 4 Neon and Gemini 4 Carbon asked to keep the comments in this round, and a new tree would need new builds, new live runs and a new shape round for one comment line (REV-193-MARMAREK-A2 PLAN.md, option B).
N5. Keep immediate reuse and the redundant-map case distinct in the reply: accepted for the PR text and the reply (REV-193-MARMAREK-A2 rounds).

## Gemini 4 Neon

N1. `style_check.py --kind shape` size warning (32 changed non-test lines): accepted. The reason is recorded in REV-193-MARMAREK-A2 NOTES.md: the rule itself is two lines; `main` has no pending-map tracking, so the change also needs the two fields, the helper that replaces both `XMapWindow()` calls, and the clearing in `process_xevent_mapnotify()`; 11 of the 32 lines are comments.

## Gemini 4 Carbon

N1. Size warning: accepted, same reason as above.
N2. Disclose both behaviour effects (the immediate withdraw-and-remap, and the managed fallback after a redundant map) in the PR text and the reply without changing the tree: accepted.
