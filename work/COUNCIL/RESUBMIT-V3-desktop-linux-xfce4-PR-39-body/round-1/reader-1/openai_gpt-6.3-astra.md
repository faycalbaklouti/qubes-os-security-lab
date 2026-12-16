1. Ctrl+Alt+L has two conflicting bindings in the Qubes Xfce defaults. The PR removes the logout binding so the shortcut locks the screen, and updates existing profiles without overwriting custom commands.

2. Qubes OS 4.3 users who press Ctrl+Alt+L in dom0 and walk away can leave their screen unlocked because the logout dialog opens instead.

3. It removes the conflicting logout binding from the defaults and from existing profiles that still have the shipped value. The panel and XF86LogOff remain available for logging out.

4. Xfce treats the two bindings as the same shortcut. Removing the logout binding leaves the intended lock command in place. Existing profiles need a migration because they store their own copies.

5. I'd check that Ctrl+Alt+L actually locks the screen on both fresh and upgraded profiles, that migration preserves custom bindings, and that running the migration twice is harmless. I'd also check whether Xfce can recreate the conflicting binding from Fedora's defaults.

6. “The logout entry came from a Fedora patch to libxfce4ui 4.12.1, not upstream.”

   “Written with AI assistance: AI traced the cause of the reported bug, wrote the patch and this text, and ran the tests above.”

7. Yes. I want to see that pressing the shortcut actually requires authentication to regain access, and that the migration was tested on an existing profile with a customized shortcut.
