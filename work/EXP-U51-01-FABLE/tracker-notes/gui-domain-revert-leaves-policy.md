# Removing sys-gui as documented leaves its qrexec policy in dom0

Kind: bug, low. No security impact demonstrated. Tracker note only: found by code analysis, no user report.

The "Reverting sys-gui" steps in the documentation remove the qube and nothing else. They are three commands, the last one `qvm-remove -f sys-gui`. dom0 keeps the policy file `50-gui-sys-gui.policy`. It also keeps the `sys-gui` lines in the include files under `/etc/qubes/policy.d/include/` (local `rwx`, and global `rwx` or `ro`). The lines name a qube that no longer exists, so they grant nothing until a qube with that name exists again. A qube created later under that name gets them.

## How to see it

On Qubes OS 4.3.2 with qubes-mgmt-salt-dom0-virtual-machines 4.3.19, with `sys-gui` set up as documented, the revert as documented gives:

```
$ qubes-prefs default_guivm dom0; qvm-prefs work guivm dom0; qvm-prefs --default work audiovm
$ qvm-shutdown --wait sys-gui; qvm-remove -f sys-gui
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-rwx:11:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:12:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:13:sys-gui sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 3, admin-global-ro 3, admin-local-rwx 2
```

This is step 9 of `run-stock-4.3.19.log` in the proof folder `QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions`. The three `ro` lines are there because earlier steps of that test had set the pillar to `ro`.

## What the pull request for the stale permissions changes

With that change, a new setup through the formula follows pillar again. A new `ro` setup removes the old `rwx` lines (step 9 passes with the change and fails without it). A qube that gets the same name by another route still gets whatever lines are left, because only the state of the formula removes them.

## Not tested

Whether a qube restored from a backup under the name `sys-gui` matches the leftover lines was not tested. The policy matches by name, so it probably does. That would matter for a backup the user doesn't trust, and it needs a system where the GUI domain was set up and reverted before.

## Possible change, not sent

One sentence in "Reverting sys-gui" that tells the user to delete `50-gui-<name>.policy` and the qube's lines in the three include files. As long as no security impact is shown, it is a documentation change without a user report, so it stays here.

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.
