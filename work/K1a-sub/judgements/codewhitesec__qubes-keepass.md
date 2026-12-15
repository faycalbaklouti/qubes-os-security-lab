# codewhitesec/qubes-keepass PR: judgement (K1a-sub)

The xprop lines for xfwm4 vs i3 at the top prove the cause in 2 lines; the table gives the result. Clear as written.

Changes:
- Title suffix `[bug:mid]` (the script does nothing on the default desktop; functional, not security).
- Video dropped: watched it (152 s, scripted); "before" is an absence of change and "after" is the rofi prompt, which the one screenshot shows. Checked the screenshot: rofi from the vault qube over KeePassXC, entry listed. Video stays in the proof folder.
- Folds 5 -> 3: before, after, i3/xfwm4 container run (the only i3 evidence, so a reviewer may open it). Environment and scripts behind the proof link (tracker 5b3e3b4).
- Added a one-line note in the After fold explaining its `exit status: 124` (harness timeout while qvm-run waits for the vault-side script), which would otherwise raise a question.
- i3-not-run and README setup differences kept. "Fixes #10" kept.
