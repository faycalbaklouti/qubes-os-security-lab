Pressing Ctrl+Alt+L in dom0 on Qubes OS 4.3 opens the logout dialog instead of locking the screen. Users who press it and walk away leave the screen unlocked.

The shipped shortcut list binds `<Primary><Alt>l` to xflock4 and `<Control><Alt>L` to xfce4-session-logout. Xfce treats both as the same shortcut and runs only one command. The logout entry came from a Fedora patch to libxfce4ui 4.12.1, not upstream.

Drop the logout entry from the list. Existing profiles have their own copy, so step 4 of update-xfce-config removes the entry only if it still has the shipped value.  Users can still log out from the panel or with XF86LogOff.

[collapsed: Testing and verification]

Fixes QubesOS/qubes-issues#10688

Written with AI assistance: AI traced the cause of the reported bug, wrote the patch and this text, and ran the tests above.
