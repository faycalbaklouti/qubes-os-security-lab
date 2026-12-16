# FACTS: QubesOS/qubes-desktop-linux-xfce4#39

Title (kept): Stop binding Ctrl+Alt+L to both lock and logout [bug:mid]
Not a security item: no attacker or isolation boundary is involved. It's a usability bug with a privacy side: a user who locks with the usual key and walks away leaves the screen unlocked.

## Symptom
On Qubes OS 4.3, pressing Ctrl+Alt+L in dom0 opens the "Log out user" dialog instead of locking the screen. A user who locks with the usual Xfce shortcut and walks away leaves the screen unlocked. Reported by a user in QubesOS/qubes-issues#10688 (the report says Ctrl+Shift+L, but that key isn't bound at all, before or after this change).

## Who is affected and when
Every R4.3 dom0 with the default Xfce shortcuts, both new profiles and existing ones. Ctrl+Alt+Delete and the panel's lock action still lock.

## Cause
The shipped list `xfce4-keyboard-shortcuts.xml` binds `<Primary><Alt>l` to `xflock4` and `<Control><Alt>L` to `xfce4-session-logout`. libxfce4ui parses both names with `gtk_accelerator_parse()`, which lowercases the key, so they are the same shortcut and only one of them runs. On R4.3 that's the logout dialog.
The `<Control><Alt>L` entry isn't from upstream. Qubes copied this list from the libxfce4ui-4.12.1-3 package in 2016 (commit 6d5525c, "No (intentional) difference from original file provided by libxfce4ui-4.12.1-3"). Fedora's patch for that package added the line: https://src.fedoraproject.org/rpms/libxfce4ui/raw/f23/f/libxfce4ui-4.12.1-keyboard-shortcuts.patch . Upstream libxfce4ui 4.12.1 and 4.18.6 bind only `<Primary><Alt>l` (to xflock4).

## The change
- Drop the `<Control><Alt>L` line from `xfce4-keyboard-shortcuts.xml`. This fixes new profiles.
- Xfce copies the defaults into the user's own list at first login, so existing profiles keep the entry. `update-xfce-config` gets step 4, which removes it with the existing `reset_xfcommand_if_default` helper (as steps 1 and 2 do), only if it still has the shipped value. A user who rebound Ctrl+Alt+L to their own command keeps it.
- Logging out still works from the panel and with the `XF86LogOff` key.
- Diff: 2 files, 5 insertions, 2 deletions, one commit.

## Why this design
This is the repository's own way to change a default for existing users: the next numbered step in `update-xfce-config` with the reset helper. Dropping only the XML line would leave every existing install broken. Rebinding the entry to xflock4 would keep two entries for one key.

## Verification
- Where: a nested Qubes OS 4.3.2 lab (dom0 Linux 6.18.64, Xen 4.19.6, libxfce4ui 4.18.6). Keys were sent and the full screen captured through QEMU. KSM was on at L0, which doesn't matter here: the test checks which command a key runs.
- Packages tested: stock xfce4-settings-qubes-4.2.5-1.fc41 from the R4.3 repo, a build of main (ca3b66e), and a build of this change.
- Before (stock and main): Ctrl+Alt+L showed the logout dialog, and the screen wasn't locked.
- After: Ctrl+Alt+L locked the screen, both on the existing profile after the next login (step 4 ran) and on a new profile.
- Regression checks on the fix build: Ctrl+Alt+Delete still locks, `xfce4-session-logout` still shows the logout dialog, Super+M still opens the Qubes app menu, a user-changed `<Control><Alt>L` binding is kept, and a second run of update-xfce-config changes nothing. The stock package was reinstalled at the end (`rpm -V` clean).
- GitLab CI on the PR passed all 23 jobs (build and install on dom0 fc41 and the VM targets).
- Not tested: Xfce inside a qube (the package is also built for templates), and the release4.3 branch. Backporting to release4.3 needs df3423e (the Super+M step) first, which keeps the update-xfce-config step numbers the same on both branches. State this as a fact; don't offer to open a backport PR.
- Proof page with full logs, screenshots and scripts: PROOF_URL

Decisive lines (verbatim from the proof's e2e.log; use at most these):
```
=== 1. Stock xfce4-settings-qubes from the Qubes R4.3 repo, fresh user profile
/commands/custom/<Control><Alt>L           xfce4-session-logout
/commands/custom/<Primary><Alt>l           xflock4
2026-12-13T02:28:37Z keys pressed together: ctrl alt l
2026-12-13T02:28:40Z The screensaver is inactive

=== 3. Build of the fix (2649e04), same user profile as before
2026-12-13T02:30:33Z logged in again; update-xfce-config step: 4
/commands/custom/<Primary><Alt>l           xflock4
2026-12-13T02:30:35Z keys pressed together: ctrl alt l
2026-12-13T02:30:38Z The screensaver is active
```
(2649e04 was the test build's commit. Its tree is the PR's tree, 838f32e1.)

Screenshots, both full-screen captures of the dom0 display, checked by eye. Embed both inside the testing fold, each with a one-line caption:
- Before, stock R4.3, Ctrl+Alt+L opens the "Log out user" dialog: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/41542becd2a6c676109046367a4bb578c69f426d/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/screens/1-stock-ctrl-alt-l.png
- After, with this change, the screen is locked (the unlock prompt appears on the next key press): https://github.com/faycalbaklouti/qubes-os-security-lab/raw/41542becd2a6c676109046367a4bb578c69f426d/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/screens/3-fix-unlock-prompt.png

## Layout guidance for the writer
- Visible text: open with the symptom ("Ctrl+Alt+L opens the logout dialog instead of locking the screen in Xfce on Qubes OS 4.3"). Then the cause in plain words (Xfce treats the two shortcuts as the same key combination, and the extra entry came from a Fedora patch). Then what changes, including the update-xfce-config step for existing profiles and that a binding the user changed is kept. No testing narration in the visible text.
- Then one bold `<details><summary><strong>Testing and verification</strong></summary>` fold. It holds three to five plain sentences (where it ran, the before and after result, the regression checks, what wasn't tested), the decisive lines above in one code block, the two screenshots, and the proof link (PROOF_URL). Put nothing else below it except the Fixes line.
- Mention Ctrl+Shift+L, if at all, as one clause among the limits.

## References
Fixes QubesOS/qubes-issues#10688
