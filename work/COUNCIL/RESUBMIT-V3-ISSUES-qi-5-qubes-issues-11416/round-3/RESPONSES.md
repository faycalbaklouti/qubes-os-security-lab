# Responses, RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11416 round 3 (prose, author Claude Opus 5.5)

RESULT: clean. I took the cut text (4 cuts) with one word changed to restore a required ground. The cut "On the stock package, sys-gui created a qube after the switch to `ro`." drops the "what was shown" ground: the style check FAILs (security-grounds: missing what was shown) on the cut text. The sentence now reads "Shown with the stock package: sys-gui created a qube after the switch to `ro`." Style check after: 0 failures, 0 warnings.

Reader answer 6 (skimmed sentences):
- "Its GPU and VNC variants use the same state.": kept. It is the scope part of the precondition ground and answers round 2's scope point. It claims only that the variants share the state, which matches the proof page ("Not covered: sys-gui-gpu and sys-gui-vnc were rendered, not set up. They call the same macro.").
- "On the stock package, ...": kept with the restored word, as above (what was shown).
- The disclosure sentence always stays.

Reader answer 5 (checks a reviewer would make: removing the key, switching back to rwx, unrelated entries kept, variants): the proof page's test table covers these for the fix (rows for the empty value, the other entries in the include files and the rendered variants). The fix PR #102 carries them, so the issue stays short.
Reader answer 7 (post-fix result): in PR #102 and on the proof page; no change to the issue.

Title: unchanged and given to the round with --question: "sys-gui keeps global write access after its permissions are lowered to ro [sec:low]". No title point was raised.
