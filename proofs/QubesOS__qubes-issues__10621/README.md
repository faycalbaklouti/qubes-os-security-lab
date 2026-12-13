# QubesOS/qubes-issues#10621: the graphical file copy now shows qubes-fs-tree-check errors

With the patch, "Copy to other qube" or "Move to other qube" on a file that `qubes-fs-tree-check` refuses shows the
error in a dialog. Before, nothing appeared on screen: `qvm-copy-to-vm.gnome` exited before dom0 was asked for a target,
and the message went only to stderr, which nobody sees when the copy is started from a file manager.

| Thunar: right-click `foo` (a symlink to `/dev/null`), "Copy to other qube" | On screen | qrexec call in dom0's journal | Same command from a script |
|---|---|---|---|
| qubes-core-agent 4.3.48-1.fc44 (official) | nothing (`shots/10621-before-02-after-click.png`) | none | exit status 1, message only on stderr |
| 4.3.48 + patch | dialog `qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"` (`shots/10621-after-02-after-click.png`) | none | exit status 1, message on stderr and in the dialog |

## Patch

qubes-core-agent-linux, `qvm-copy-to-vm.gnome: show qubes-fs-tree-check errors in a dialog`
(`patch/qubes-core-agent-linux-fix-filecopy-gui-tree-check-error.patch`, +18/-3): commit `6d3055a6ef3c` on `main`
`573c5c057134`. The lab packages were built from the same change cherry-picked on `release4.3` `e1cf5585`
(`71a9c9d45396`). The script is byte-identical at `v4.3.48`, on `release4.3` and on `main` (sha256 `f316db20...`),
and the two patched versions are identical (`0958b350...`). Fedora's RPM build rewrites only the shebang to
`#!/usr/bin/bash` (brp-mangle-shebangs), which is why the installed files hash differently (official `b9f06eff...`,
patched `5e68bc58...`).

## Environment

- Nested Qubes OS 4.3.2 lab under QEMU/KVM (6 vCPU, 14 GiB) on an AWS host. **KSM is on at L0** (QEMU `mem-merge=on`).
  Nothing here depends on timing or memory accounting.
- dom0: kernel 6.18.64-1.qubes.fc41, Xen 4.19.6-7, qubes-core-dom0 4.3.53, qubes-core-dom0-linux 4.3.26,
  qubes-core-qrexec-dom0 4.3.15, qubes-gui-daemon 4.3.20 (`logs/environment.log`). Real Xorg `:0` at 1280x800 with an
  XFCE session for `user`. Lab-only setting: LightDM autologin for `user` and screen blanking off, so the session runs
  without typing a password (`logs/lab-setup.log`).
- Screenshots are QMP screendumps of the whole lab screen. Clicks and typing are real pointer and keyboard events sent to
  dom0's X server with `xdotool`; they reach the qube through the Qubes GUI protocol like a user's mouse.
- Template: throwaway clone of fedora-44-xfce (Thunar 4.20.9, zenity 4.2.2, VM kernel 6.18.64-1.fc41, PVH). AppVMs
  `e2e-if2-src` (source) and `e2e-if2-dst` (target), no network.
- Before: the official `qubes-core-agent-4.3.48-1.fc44`. After: `qubes-core-agent-4.3.48-1.if2.1fix.fc44` and its
  subpackages, built with `rpmbuild` from the upstream spec in a Fedora 44 container, installed in the template with
  `dnf` (`logs/builds.log`, `logs/install.log`).

## Other entry points (patched)

| Entry point | Result |
|---|---|
| `qvm-move-to-vm.gnome` on the same symlink | same dialog, exit status 1, `foo` still there (nothing deleted) |
| `qvm-copy-to-vm.kde` without kdialog installed | falls back to zenity, same message, exit status 1 |
| `qvm-copy-to-vm.kde` with kdialog 26.08.3 installed in the template | kdialog error dialog (`shots/10621-after-kde-kdialog.png`), exit status 1 |
| debian-13-xfce (zenity 4.1.90, qubes-core-agent 4.3.48-1+deb13u1): patched script copied over the packaged one in a throwaway qube's root (not persistent, no .deb built) | same zenity dialog (`shots/10621-after-debian13-dialog.png`) |

## Regression (patched template)

| Check | Result |
|---|---|
| Thunar "Copy to other qube" on `regular.txt` with the default `ask` policy, target typed into dom0's prompt | prompt shown, file arrived with the same sha256, no error dialog (`shots/regression-gui-0[1-4]-*.png`, `logs/regression-gui.log`) |
| `qvm-actions.sh move` on a regular file | exit status 0, arrived with the same sha256, source removed |
| file name containing a TAB (not safe for display) | `qubes-fs-tree-check` exit status 2, copy sent as `qubes.Filecopy+allow-all-names`, exit status 0, no error dialog, file arrived |
| directory with a relative symlink inside | exit status 0, symlink recreated, readable |
| ShellCheck 0.11.0 (Fedora 44), the CI command over the repo's 113 shell scripts | clean on `main` and on the branch (`logs/shellcheck.log`) |

The scripted regressions used a temporary policy line `qubes.Filecopy * e2e-if2-src @default allow target=e2e-if2-dst`,
removed afterwards (`logs/regression.log`). The `Unrecognized value "gl-disable"` lines in the logs are printed by
zenity (GTK 4) whenever it runs in this template, for example for the progress bar; they are unrelated to the patch.

## Not covered

- Dolphin, Nautilus and Caja menus were not driven. They call the same `.kde`/`.gnome` scripts, which were run directly.
- No .deb was built; on Debian the script was copied over the packaged file.
- The kdialog progress bar path is unchanged and was not retested.
