# Lane edits to the writer's text before the prose round

The writer (prose_writer.py, clean context, model claude-opus-5-5) wrote `body-writer.md`. This lane (Claude Opus 5.5) added the disclosure sentence as the last line (`body-r0.md`) and made only the edits below, each answering a style-check finding (`body-r1.md`). The text then went to the cut-only prose round.

- Before: Whoever controls an interface qube (`sys-gui`, `sys-gui-gpu` or `sys-gui-vnc`) keeps global write access to the Admin API in dom0 after the user lowers `admin-global-permissions` in pillar. This happens when the user changes it from `rwx` to `ro` or removes the key, then applies the state again. On Qubes OS 4.3.2 with the stock package (4.3.19-1), `sys-gui` created a qube and set a global property after the change to `ro`.
  After: An attacker who controls an interface qube keeps global write access to the Admin API in dom0 after the user lowers its global permissions in pillar. This happens when the user changes them from `rwx` to `ro` or removes the setting, then applies the state again. I showed this on Qubes OS 4.3.2 with the stock package (4.3.19-1): `sys-gui` created a qube and set a global property after the change to `ro`.
  Why: style-check FAIL security-grounds (no attacker word, no 'what was shown' word in the first two paragraphs) and WARN lead and W11 [high] on sentence 1 (four code names). Sentence 1 now names the attacker by role, as D4.1 and the QSBs do, and no code; the key name stays in the diff and the commit message. Sentence 3 says what was shown with 'I showed this'. No fact added or removed: sys-gui-gpu and sys-gui-vnc are still named in the testing fold.

- Before: The two include files also hold other qubes' entries and the user's own rules.
  After: The two include files also hold entries of other qubes and the user's own rules.
  Why: style-check WARN W12 [high]: two possessives in one sentence; one is now an of-phrase.
