# PLAN: QubesOS/qubes-desktop-linux-xfce4#39, keep or rewrite the code

Problem: on R4.3 dom0, Ctrl+Alt+L opens the logout dialog instead of locking the screen (QubesOS/qubes-issues#10688, reported by a user). The shipped default shortcut list binds `<Primary><Alt>l` to `xflock4` and `<Control><Alt>L` to `xfce4-session-logout`; both parse to the same key, and Xfce copied the list into every existing user's own settings at first login.

The PR now (head 4fdf2b8, tree 838f32e1, one commit on `main` ca3b66e): removes the `<Control><Alt>L` line from `xfce4-keyboard-shortcuts.xml`, and adds step 4 to `update-xfce-config`, which calls the existing `reset_xfcommand_if_default "<Control><Alt>L" "xfce4-session-logout"` and raises the step counter to 4. 2 files, 5 insertions, 2 deletions. No review or comment yet; CI passed (23 jobs); proven end to end on this tree (stock, build of main, this branch on an existing and a new profile, regressions).

## Options

A. Keep the commit as it is (pr-keep). Nothing is pushed; the prose step writes the body again from FACTS.md.
   + It is the pattern the repository guide prescribes for a changed default: "adds the next step ... Use reset_xfconf_if_default / reset_xfcommand_if_default so only values still at the old default change". Steps 1 and 2 (6a11776, a9a04a3, ITL, merged by marmarek) do exactly this; step 3 (df3423e, merged Nov 2026) gives the same reason in its message ("Xfce copies the defaults into the user's own list at first login").
   + Fedora fixed the identical conflict by deleting the same line in libxfce4ui-4.12.1-5 (Red Hat bug 1229218, July 2016); upstream never had the entry.
   - The step comment says "logged out" where the key opened the logout dialog. A wording nit.
B. Reword only (the step comment, or the commit message with the Fedora history), same behaviour, force-push.
   + Slightly more exact.
   - A new tree for wording: new proof run, new shape round, a replaced signed commit and a new CI run on a PR nobody has reviewed yet. The Fedora history can go in the PR body.
C. Shrink to the XML line alone (drop the migration step).
   + One line.
   - Existing installs, the reporter's included, keep the bug: their profile holds `/commands/custom/<Control><Alt>L` (seen in the proof). Guide, Avoid: "A changed default without a migration step or a note on existing users"; kde#21: "This doesn't really work for existing installs".
D. Point `<Control><Alt>L` at `xflock4` instead of removing it.
   - Two entries for one key stay; neither upstream nor Fedora has such an entry.

## Maintainers' preference

A. Evidence: the repository guide (section 2, update-xfce-config steps), the merged steps 1-3 with the same helper and reasoning, kde#21 on existing installs, and Fedora's own fix. Nothing in the issue or on the PR asks for another design.

Out of scope: a release4.3 backport (the maintainers' call; release4.3 lacks step 3, so the PR body offers one); Qubes binding Ctrl+Alt+Delete to lock where upstream 4.18 binds it to logout (unrelated, unchanged).

## Decision

A, unless the shape round on tree 838f32e1 says shrink.
