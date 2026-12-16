Pressing Ctrl+Alt+L in dom0 on Qubes OS 4.3 opens the logout dialog instead of locking the screen. Users who press it and walk away leave the screen unlocked.

The shipped shortcut list binds `<Primary><Alt>l` to xflock4 and `<Control><Alt>L` to xfce4-session-logout. Xfce treats both as the same shortcut and runs only one command. The logout entry came from a Fedora patch to libxfce4ui 4.12.1, not upstream.

Drop the logout entry from the list. Existing profiles have their own copy, so step 4 of update-xfce-config removes the entry only if it still has the shipped value.  Users can still log out from the panel or with XF86LogOff.

<details><summary><strong>Testing and verification</strong></summary>

I tested on a nested Qubes OS 4.3.2 install with libxfce4ui 4.18.6, sending keys and capturing the screen through QEMU. On stock R4.3 and main, Ctrl+Alt+L showed the logout dialog. After the fix, it locked the screen on new profiles and on existing profiles after the next login. Ctrl+Alt+Delete still locks, custom Ctrl+Alt+L bindings survive, and rerunning update-xfce-config changes nothing. I didn't test Xfce inside a qube or the release4.3 branch, which needs df3423e before this so the step numbers match.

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

Before, on stock R4.3, Ctrl+Alt+L opens the "Log out user" dialog:

![Stock R4.3: Ctrl+Alt+L opens the logout dialog](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/41542becd2a6c676109046367a4bb578c69f426d/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/screens/1-stock-ctrl-alt-l.png)

After: the screen locks and the next key press shows the unlock prompt:

![With this change: the screen is locked](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/41542becd2a6c676109046367a4bb578c69f426d/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/screens/3-fix-unlock-prompt.png)

Full logs, screenshots and scripts: PROOF_URL

</details>

Fixes QubesOS/qubes-issues#10688

Written with AI assistance: AI traced the cause of the reported bug, wrote the patch and this text, and ran the tests above.
