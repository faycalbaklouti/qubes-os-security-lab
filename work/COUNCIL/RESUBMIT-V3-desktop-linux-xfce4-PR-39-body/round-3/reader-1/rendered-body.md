In dom0 on Qubes OS 4.3, Ctrl+Alt+L opens the logout dialog. If you walk away, the screen stays unlocked.

The defaults use `<Primary><Alt>l` for locking and `<Control><Alt>L` for logout. Xfce treats both as one shortcut and runs only one command.

Drop the logout entry. Existing profiles have their own copy, so step 4 of `update-xfce-config` removes the entry only if it matches the default. Logout still works from the panel or with `XF86LogOff`.

[collapsed: Testing and verification]

Fixes QubesOS/qubes-issues#10688

Written with AI assistance: AI agents traced the cause of a user report, wrote the patch and this text, and ran the tests on nested Qubes OS 4.3.2 with nothing checked by hand.
