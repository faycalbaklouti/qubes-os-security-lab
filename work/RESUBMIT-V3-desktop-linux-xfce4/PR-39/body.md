In dom0 on Qubes OS 4.3, Ctrl+Alt+L opens the logout dialog instead of locking the screen. If you walk away, the screen stays unlocked.

The defaults use `<Primary><Alt>l` for locking and `<Control><Alt>L` for logout. Xfce treats both as one shortcut and runs only one command.

Drop the logout entry. Existing profiles have their own copy, so step 4 of `update-xfce-config` removes the entry only if it matches the default. Logout still works from the panel or with `XF86LogOff`.

<details><summary><strong>Testing and verification</strong></summary>

I tested on a nested Qubes OS 4.3.2 install with libxfce4ui 4.18.6, sending keys and capturing the screen through QEMU. On stock R4.3 and main, Ctrl+Alt+L showed the logout dialog. After the fix, it locked the screen on new profiles and on existing profiles after the next login. Ctrl+Alt+Delete still locks, custom Ctrl+Alt+L bindings survive, and rerunning `update-xfce-config` changes nothing. I didn't test Xfce inside a qube or the release4.3 branch, which needs df3423e before this so the step numbers match.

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

Stock R4.3: Ctrl+Alt+L opens the "Log out user" dialog:

![Stock R4.3: Ctrl+Alt+L opens the logout dialog](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/5a91aafd5097a68215bb52ce4666df0394e804a2/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/screens/1-stock-ctrl-alt-l.png)

After: the screen locks and the next key press shows the unlock prompt:

![With this change: the screen is locked](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/5a91aafd5097a68215bb52ce4666df0394e804a2/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/screens/3-fix-unlock-prompt.png)

Full logs, screenshots and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5a91aafd5097a68215bb52ce4666df0394e804a2/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/README.md

</details>

Fixes QubesOS/qubes-issues#10688

Written with AI assistance: AI agents traced the cause of a user report, wrote the patch and this text, and ran the tests on nested Qubes OS 4.3.2 with nothing checked by hand.
