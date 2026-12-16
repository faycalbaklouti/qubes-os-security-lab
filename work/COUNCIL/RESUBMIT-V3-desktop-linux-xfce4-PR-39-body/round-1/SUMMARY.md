# Council RESUBMIT-V3-desktop-linux-xfce4-PR-39-body, round 1 (prose, QubesOS/qubes-desktop-linux-xfce4), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-xfce4-PR-39-body/round-1/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A user who locks the screen with this shortcut and walks away leaves it unlocked." WITH "Users who press it and walk away leave the screen unlocked."
- REPLACE "Xfce reads both as the same key combination, so only one of them runs, and on R4.3 that's the logout dialog." WITH "Xfce treats both as the same shortcut and runs only one command."
- REPLACE "Upstream libxfce4ui doesn't have the second entry. It came from a Fedora patch to the libxfce4ui 4.12.1 package that this list was copied from." WITH "The logout entry came from a Fedora patch to libxfce4ui 4.12.1, not upstream."
- REPLACE "Existing profiles already have their own copy of it, so update-xfce-config gets a step 4 that removes it there too, but only if it still has the shipped value." WITH "Existing profiles have their own copy, so step 4 of update-xfce-config removes the entry only if it still has the shipped value."
- DELETE "A user who bound Ctrl+Alt+L to their own command keeps that binding."
- REPLACE "Logout is still available from the panel and the XF86LogOff key." WITH "Users can still log out from the panel or with XF86LogOff."
- REPLACE "With the stock R4.3 package and with main, Ctrl+Alt+L showed the logout dialog." WITH "On stock R4.3 and main, Ctrl+Alt+L showed the logout dialog."
- REPLACE "With this change it locked the screen, both on an existing profile after the next login and on a new profile." WITH "After the fix, it locked the screen on new profiles and on existing profiles after the next login."
- REPLACE "Ctrl+Alt+Delete still locks, a Ctrl+Alt+L binding the user changed is kept, and running update-xfce-config a second time changes nothing." WITH "Ctrl+Alt+Delete still locks, custom Ctrl+Alt+L bindings survive, and rerunning update-xfce-config changes nothing."
- REPLACE "After this change, the screen is locked, and the unlock prompt appears on the next key press:" WITH "After: the screen locks and the next key press shows the unlock prompt:"

### Reader

1. Ctrl+Alt+L has two conflicting bindings in the Qubes Xfce defaults. The PR removes the logout binding so the shortcut locks the screen, and updates existing profiles without overwriting custom commands.

2. Qubes OS 4.3 users who press Ctrl+Alt+L in dom0 and walk away can leave their screen unlocked because the logout dialog opens instead.

3. It removes the conflicting logout binding from the defaults and from existing profiles that still have the shipped value. The panel and XF86LogOff remain available for logging out.

4. Xfce treats the two bindings as the same shortcut. Removing the logout binding leaves the intended lock command in place. Existing profiles need a migration because they store their own copies.

5. I'd check that Ctrl+Alt+L actually locks the screen on both fresh and upgraded profiles, that migration preserves custom bindings, and that running the migration twice is harmless. I'd also check whether Xfce can recreate the conflicting binding from Fedora's defaults.

6. “The logout entry came from a Fedora patch to libxfce4ui 4.12.1, not upstream.”

   “Written with AI assistance: AI traced the cause of the reported bug, wrote the patch and this text, and ran the tests above.”

7. Yes. I want to see that pressing the shortcut actually requires authentication to regain access, and that the migration was tested on an existing profile with a customized shortcut.
