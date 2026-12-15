On Qubes OS 4.3, pressing Ctrl+Alt+L in dom0 opens the "Log out user" dialog instead of locking the screen. Someone who locks with the usual Xfce shortcut and walks away leaves the screen unlocked.

The default shortcut list binds `<Primary><Alt>l` to `xflock4` and `<Control><Alt>L` to `xfce4-session-logout`. libxfce4ui parses both names with `gtk_accelerator_parse()`, which lowercases the key, so they are the same shortcut and only one of them runs. The `<Control><Alt>L` entry came from Fedora's libxfce4ui 4.12.1 package, which this list was copied from in 2016 (6d5525c); upstream libxfce4ui never had it.

This drops the entry. Xfce copies the defaults into the user's own list at first login, so `update-xfce-config` gets a step that removes it there too, unless the user changed it (with `reset_xfcommand_if_default`, like the earlier steps). Logging out still works from the panel and with the `XF86LogOff` key. The issue says Ctrl+Shift+L; that key isn't bound at all, before or after this change.

| dom0 package | Ctrl+Alt+L |
|---|---|
| stock xfce4-settings-qubes-4.2.5-1.fc41 | logout dialog, screen not locked |
| build of main (ca3b66e) | logout dialog, screen not locked |
| build of this branch | screen locked (existing user after the next login, and a new profile) |

Before, on stock R4.3:

![Ctrl+Alt+L on stock R4.3 opens the logout dialog](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/41542becd2a6c676109046367a4bb578c69f426d/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/screens/1-stock-ctrl-alt-l.png)

After, with this branch (the unlock prompt shown on the next key press):

![Ctrl+Alt+L with this branch locks the screen](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/41542becd2a6c676109046367a4bb578c69f426d/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/screens/3-fix-unlock-prompt.png)

Tested on Qubes OS 4.3.2 in a nested lab (dom0 on Xen 4.19.6, under KVM with KSM on at L0), with keys sent and the screen captured through QEMU, for the three packages in the table. With this branch, Ctrl+Alt+Delete, the logout dialog, Super+M and user-changed bindings still work. Not tested: Xfce in a qube (this package is also built for templates). Full logs, screenshots and the test script: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/41542becd2a6c676109046367a4bb578c69f426d/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/README.md

<details><summary>Before: stock xfce4-settings-qubes-4.2.5-1.fc41 (new user profile), then a build of main (ca3b66e)</summary>

Install the package, log out, move the Xfce profile aside (stock run only), log in at the greeter, list the bindings, press Ctrl+Alt+L (QMP `send-key ctrl alt l`), capture the screen, ask `xfce4-screensaver-command -q`. The build of main runs the same steps with the profile from the previous login.

```
=== Environment (2026-12-13T02:27:36Z)
L0 host aws-kvm-host, boot_id f5499e3c-8777-430a-b19c-e05bdad32330, KSM run=1: nested lab, KSM on at L0
dom0
dom0 boot_id ef04b7d3-8175-4dc6-b94c-2c7c6f07a0c6
6.18.64-1.qubes.fc41.x86_64
xen_extra              : .6
xen_version            : 4.19.6
qubes-release-4.3-6.fc41.noarch
xfce4-settings-qubes-4.2.5-1.0.if9base.fc41.noarch
libxfce4ui-4.18.6-2.fc41.x86_64
xfce4-settings-4.18.6-2.fc41.x86_64
xfce4-session-4.18.4-3.fc41.x86_64
xfce4-screensaver-4.18.4-5.fc41.x86_64
xfwm4-4.18.0-4.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
01d6b4ac41fd846316d239d3c0264fecb7a6172d266158eeab4661512d8d09c2  stock-xfce4-settings-qubes-4.2.5-1.fc41.noarch.rpm
daa4591ecd2f8b50c1463825e394886f33e836a5d7dcd8641caf764e2622cf85  xfce4-settings-qubes-4.2.5-1.0.if9base.fc41.noarch.rpm
b88c6c4ac79237b8437add24642da574cf70bae5022356e29e2a2503f54400aa  xfce4-settings-qubes-4.2.5-1.1.if9fix.fc41.noarch.rpm

=== 1. Stock xfce4-settings-qubes from the Qubes R4.3 repo, fresh user profile (2026-12-13T02:27:40Z)
Cleaning up / removing...
xfce4-settings-qubes-4.2.5-1.0.if9base########################################
xfce4-settings-qubes-4.2.5-1.fc41.noarch
rpm -V xfce4-settings-qubes: clean
xfce4-settings-qubes-4.2.5-1.fc41.noarch
<Control><Alt>L entries in the shipped shortcut list: 1
2026-12-13T02:28:06Z logged out, greeter shown
moved the user's Xfce profile aside to /root/if9/backup/profile-1797128888
menus
pulse
qubes-xfce-config-update.lock
Thunar
user-dirs.dirs
user-dirs.locale
2026-12-13T02:28:12Z typed the user's password and Enter
2026-12-13T02:28:36Z logged in again; update-xfce-config step: 2
/commands/custom/<Control><Alt>L           xfce4-session-logout
/commands/custom/<Primary><Alt>Delete      xflock4
/commands/custom/<Primary><Alt>l           xflock4
/commands/custom/XF86LogOff                xfce4-session-logout
2026-12-13T02:28:37Z keys pressed together: ctrl alt l
2026-12-13T02:28:40Z full-screen capture: screens/1-stock-ctrl-alt-l.png
2026-12-13T02:28:40Z The screensaver is inactive
2026-12-13T02:28:40Z keys pressed together: esc

=== 2. Build of main (ca3b66e, the PR base) (2026-12-13T02:28:42Z)
Cleaning up / removing...
xfce4-settings-qubes-4.2.5-1.fc41     ########################################
xfce4-settings-qubes-4.2.5-1.0.if9base.fc41.noarch
xfce4-settings-qubes-4.2.5-1.0.if9base.fc41.noarch
<Control><Alt>L entries in the shipped shortcut list: 1
2026-12-13T02:28:58Z logged out, greeter shown
2026-12-13T02:29:02Z typed the user's password and Enter
2026-12-13T02:29:26Z logged in again; update-xfce-config step: 3
/commands/custom/<Control><Alt>L           xfce4-session-logout
/commands/custom/<Primary><Alt>Delete      xflock4
/commands/custom/<Primary><Alt>l           xflock4
/commands/custom/<Super>m                  qubes-app-menu
/commands/custom/XF86LogOff                xfce4-session-logout
2026-12-13T02:29:27Z keys pressed together: ctrl alt l
2026-12-13T02:29:31Z full-screen capture: screens/2-main-ctrl-alt-l.png
2026-12-13T02:29:31Z The screensaver is inactive
2026-12-13T02:29:31Z keys pressed together: esc
```

</details>

<details><summary>After: build of this branch, existing profile and new profile</summary>

Install the build, log in again (update-xfce-config runs step 4), list the bindings, press Ctrl+Alt+L, then a key to show the unlock prompt. Repeat with a new profile.

```
=== 3. Build of the fix (2649e04), same user profile as before (2026-12-13T02:29:33Z)
Cleaning up / removing...
xfce4-settings-qubes-4.2.5-1.0.if9base########################################
xfce4-settings-qubes-4.2.5-1.1.if9fix.fc41.noarch
xfce4-settings-qubes-4.2.5-1.1.if9fix.fc41.noarch
<Control><Alt>L entries in the shipped shortcut list: 0
2026-12-13T02:30:13Z logged out, greeter shown
2026-12-13T02:30:16Z typed the user's password and Enter
2026-12-13T02:30:33Z logged in again; update-xfce-config step: 4
/commands/custom/<Primary><Alt>Delete      xflock4
/commands/custom/<Primary><Alt>l           xflock4
/commands/custom/<Super>m                  qubes-app-menu
/commands/custom/XF86LogOff                xfce4-session-logout
2026-12-13T02:30:35Z keys pressed together: ctrl alt l
2026-12-13T02:30:38Z full-screen capture: screens/3-fix-ctrl-alt-l.png
2026-12-13T02:30:38Z The screensaver is active
2026-12-13T02:30:40Z keys pressed together: shift
2026-12-13T02:30:42Z full-screen capture: screens/3-fix-unlock-prompt.png
2026-12-13T02:30:43Z typed the user's password and Enter
2026-12-13T02:30:46Z The screensaver is inactive

=== 5. Build of the fix, fresh user profile (new install) (2026-12-13T02:31:43Z)
2026-12-13T02:32:05Z logged out, greeter shown
moved the user's Xfce profile aside to /root/if9/backup/profile-1797129125
menus
pulse
qubes-xfce-config-update.lock
Thunar
user-dirs.dirs
user-dirs.locale
2026-12-13T02:32:09Z typed the user's password and Enter
2026-12-13T02:32:23Z logged in again; update-xfce-config step: 4
/commands/custom/<Primary><Alt>Delete      xflock4
/commands/custom/<Primary><Alt>l           xflock4
/commands/custom/<Super>m                  qubes-app-menu
/commands/custom/XF86LogOff                xfce4-session-logout
2026-12-13T02:32:24Z keys pressed together: ctrl alt l
2026-12-13T02:32:27Z full-screen capture: screens/5-fix-fresh-ctrl-alt-l.png
2026-12-13T02:32:27Z The screensaver is active
2026-12-13T02:32:29Z keys pressed together: shift
2026-12-13T02:32:32Z typed the user's password and Enter
2026-12-13T02:32:35Z The screensaver is inactive
```

</details>

<details><summary>Regression checks and restore</summary>

Ctrl+Alt+Delete, `xfce4-session-logout`, Super+M, the three update-xfce-config cases, then the stock package again (`rpm -V` clean).

```
=== 4. Regression checks on the fix build (2026-12-13T02:31:17Z)
Ctrl+Alt+Delete still locks:
2026-12-13T02:31:17Z keys pressed together: ctrl alt delete
2026-12-13T02:31:20Z The screensaver is active
2026-12-13T02:31:24Z keys pressed together: shift
2026-12-13T02:31:27Z typed the user's password and Enter
2026-12-13T02:31:30Z The screensaver is inactive
The logout dialog still opens from xfce4-session-logout (panel action):
2026-12-13T02:31:33Z full-screen capture: screens/4-fix-logout-dialog.png
2026-12-13T02:31:33Z keys pressed together: esc
Super+M still opens the Qubes app menu:
2026-12-13T02:31:35Z keys pressed together: meta_l m
2026-12-13T02:31:39Z full-screen capture: screens/4-fix-super-m.png
2026-12-13T02:31:39Z keys pressed together: esc
update-xfce-config keeps a binding the user changed:
case A: the user bound <Control><Alt>L to their own command
  update-xfce-config rc=0, value now: xfce4-terminal, step 4
case B: the entry still has the shipped value
  update-xfce-config rc=0, value now: Property "/commands/custom/<Control><Alt>L" does not exist on channel "xfce4-keyboard-shortcuts"., step 4
case C: running it again changes nothing
  update-xfce-config rc=0, step 4

=== 6. Restore the stock package (2026-12-13T02:32:35Z)
Cleaning up / removing...
xfce4-settings-qubes-4.2.5-1.1.if9fix.########################################
xfce4-settings-qubes-4.2.5-1.fc41.noarch
rpm -V xfce4-settings-qubes: clean
2026-12-13T02:32:53Z logged out, greeter shown
moved the user's Xfce profile aside to /root/if9/backup/profile-1797129173
menus
pulse
qubes-xfce-config-update.lock
Thunar
user-dirs.dirs
user-dirs.locale
2026-12-13T02:32:57Z typed the user's password and Enter
2026-12-13T02:33:06Z logged in again; update-xfce-config step: 2
E2E_DONE 2026-12-13T02:33:06Z
```

</details>

For release4.3: the commit applies cleanly on top of the Super+M step (df3423e), which release4.3 doesn't have yet, and taking both keeps the `update-xfce-config` step numbers the same on both branches. I can open a release4.3 PR if you want one.

Fixes QubesOS/qubes-issues#10688

Written with AI assistance.
