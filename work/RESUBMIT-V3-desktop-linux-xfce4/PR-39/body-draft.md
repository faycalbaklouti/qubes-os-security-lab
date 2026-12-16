Stop binding Ctrl+Alt+L to both lock and logout

On Qubes OS 4.3, pressing Ctrl+Alt+L in dom0 opens the logout dialog instead of locking the screen. A user who locks the screen with this shortcut and walks away leaves it unlocked.

The shipped shortcut list binds `<Primary><Alt>l` to xflock4 and `<Control><Alt>L` to xfce4-session-logout. Xfce reads both as the same key combination, so only one of them runs, and on R4.3 that's logout. Upstream libxfce4ui doesn't have the second entry. It came from a Fedora patch to the libxfce4ui 4.12.1 package that this list was copied from.

This change removes the logout entry. Existing profiles already have their own copy of it, so update-xfce-config gets a step 4 that removes it there too, but only if it still has the shipped value. A user who bound Ctrl+Alt+L to their own command keeps that binding. Logout is still available from the panel and the XF86LogOff key.

<details><summary><strong>Testing and verification</strong></summary>

I tested on a nested Qubes OS 4.3.2 install with libxfce4ui 4.18.6, sending keys and capturing the screen through QEMU. With the stock R4.3 package and with main, Ctrl+Alt+L showed the logout dialog. With this change it locked the screen, both on an existing profile after the next login and on a new profile. Ctrl+Alt+Delete still locks, a Ctrl+Alt+L binding the user changed is kept, and running update-xfce-config a second time changes nothing. I didn't test Xfce inside a qube or the release4.3 branch, which needs df3423e before this so the step numbers match.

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

After this change, the screen is locked, and the unlock prompt appears on the next key press:

![With this change: the screen is locked](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/41542becd2a6c676109046367a4bb578c69f426d/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/screens/3-fix-unlock-prompt.png)

Full logs, screenshots and scripts: PROOF_URL

</details>

Fixes QubesOS/qubes-issues#10688
