# qubes-issues#10621: with the patch, the graphical file copy shows the errors of qubes-fs-tree-check

A copy or move started from a file manager fails with no message on screen when the file-tree check in the qube refuses the file. With the patch the error appears in a dialog. The test used Thunar in a qube on Qubes OS 4.3.2, which ran inside QEMU/KVM.

The logs of the two runs are [`logs/10621-before.log`](logs/10621-before.log) and [`logs/10621-after.log`](logs/10621-after.log).

Issue: [QubesOS/qubes-issues#10621](https://github.com/QubesOS/qubes-issues/issues/10621). Pull request: [QubesOS/qubes-core-agent-linux#716](https://github.com/QubesOS/qubes-core-agent-linux/pull/716), opened on 13 December 2026. Its diff equals the patch file in this folder.

## Result

In Thunar, `foo` is a symlink to `/dev/null`. The test is a right-click on it and "Copy to other qube". `qubes-fs-tree-check` refuses such a file.

| Package in the qube | On screen | Same command from a script |
|---|---|---|
| official 4.3.48 | nothing | exit status 1, message only on stderr |
| 4.3.48 + patch | error dialog | exit status 1, message on stderr and in the dialog |

The official package is qubes-core-agent 4.3.48-1.fc44. With both packages, the dom0 journal shows no qrexec call. The dialog says `qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"`.

Before the patch, `qvm-copy-to-vm.gnome` exited before dom0 was asked for a target. The message went only to stderr, which nobody sees when the copy is started from a file manager. "Move to other qube" behaves the same way.

![Official package: Thunar after the click, with no dialog](shots/10621-before-02-after-click.png)

Official package, after the click. Nothing appears on screen.

![Patched package: an error dialog with the message of qubes-fs-tree-check](shots/10621-after-02-after-click.png)

Patched package, after the click. The dialog shows the error.

### Other entry points, patched

| Entry point | Result |
|---|---|
| `qvm-move-to-vm.gnome` on the same symlink | same dialog, exit status 1, `foo` still there (nothing deleted) |
| `qvm-copy-to-vm.kde` without kdialog installed | falls back to zenity, same message, exit status 1 |
| `qvm-copy-to-vm.kde` with kdialog 26.08.3 installed in the template | kdialog error dialog ([screenshot](shots/10621-after-kde-kdialog.png)), exit status 1 |
| debian-13-xfce, with the patched script copied over the packaged one | same zenity dialog ([screenshot](shots/10621-after-debian13-dialog.png)) |

The Debian row used zenity 4.1.90 and qubes-core-agent 4.3.48-1+deb13u1. The script was copied into the root of a throwaway qube, which is not persistent. No .deb was built.

### Normal use, patched template

| Check | Result |
|---|---|
| Thunar "Copy to other qube" on `regular.txt` with the default `ask` policy, target typed into the dom0 prompt | prompt shown, file arrived with the same sha256, no error dialog |
| `qvm-actions.sh move` on a regular file | exit status 0, arrived with the same sha256, source removed |
| file name containing a TAB (not safe for display) | copy sent with all names allowed, exit status 0, no error dialog, file arrived |
| directory with a relative symlink inside | exit status 0, symlink recreated, readable |
| ShellCheck 0.11.0 (Fedora 44), the CI command over the repo's 113 shell scripts | clean on `main` and on the branch |

For the TAB name, `qubes-fs-tree-check` gives exit status 2, and the copy is sent as `qubes.Filecopy+allow-all-names`. The ShellCheck output is in [`logs/shellcheck.log`](logs/shellcheck.log).

The first row is in `shots/regression-gui-0[1-4]-*.png` and [`logs/regression-gui.log`](logs/regression-gui.log). The scripted checks are in [`logs/regression.log`](logs/regression.log). They used a temporary policy line, removed afterwards: `qubes.Filecopy * <source> @default allow target=<target>`, with the names of the two test qubes.

The logs contain lines with `Unrecognized value "gl-disable"`. zenity (GTK 4) prints them whenever it runs in this template, for example for the progress bar. They are unrelated to the patch.

## Patch

The patch is for qubes-core-agent-linux: `qvm-copy-to-vm.gnome: show qubes-fs-tree-check errors in a dialog`, +18/-3. The file is [`patch/qubes-core-agent-linux-fix-filecopy-gui-tree-check-error.patch`](patch/qubes-core-agent-linux-fix-filecopy-gui-tree-check-error.patch).

- The change is commit `6d3055a6ef3c`, on top of main at `573c5c057134`. The pull request carries the same change as commit `ea469216c801`.
- The test packages were built from the same change, cherry-picked on `release4.3` at `e1cf5585`. That commit is `71a9c9d45396`.
- The script is byte-identical at the tag v4.3.48, on release4.3 and on main. Its sha256 is `f316db20...`. The two patched versions are identical too, with `0958b350...`.
- The Fedora RPM build rewrites only the shebang, to `#!/usr/bin/bash` (brp-mangle-shebangs). That is why the installed files hash differently: `b9f06eff...` for the official one and `5e68bc58...` for the patched one.

## Environment

- Qubes OS 4.3.2 inside QEMU/KVM (6 vCPU, 14 GiB) on an Amazon EC2 host.
- KSM was on at the outer host, with QEMU `mem-merge=on`. Nothing here depends on timing or memory accounting.
- dom0: kernel 6.18.64-1.qubes.fc41, Xen 4.19.6-7, qubes-core-dom0 4.3.53, qubes-core-dom0-linux 4.3.26, qubes-core-qrexec-dom0 4.3.15 and qubes-gui-daemon 4.3.20 ([`logs/environment.log`](logs/environment.log)).
- Display: a real Xorg `:0` at 1280x800 with an XFCE session for `user`.
- One setting exists only for the test: LightDM autologin for `user`, with screen blanking off. So the session runs without typing a password ([`logs/lab-setup.log`](logs/lab-setup.log)).
- Template: a throwaway clone of fedora-44-xfce with Thunar 4.20.9 and zenity 4.2.2. The qube kernel is 6.18.64-1.fc41, PVH.
- Test qubes: two app qubes with no network, one as the source and one as the target.
- Before: the official `qubes-core-agent-4.3.48-1.fc44`.
- After: `qubes-core-agent-4.3.48-1.if2.1fix.fc44` and its subpackages. They were built with `rpmbuild` from the upstream spec in a Fedora 44 container and installed in the template with `dnf`. The logs are [`logs/builds.log`](logs/builds.log) and [`logs/install.log`](logs/install.log).

The screenshots are QMP screendumps of the whole screen. Clicks and typing are real pointer and keyboard events, sent to the dom0 X server with `xdotool`. They reach the qube through the Qubes GUI protocol, like a user's mouse.

## Files

- [`logs/`](logs/): all logs. The two main ones are linked at the top.
- [`shots/`](shots/): the screenshots of both runs, of the other entry points and of the regression check.
- [`patch/`](patch/): the patch file.
- [`traces.md`](traces.md): folded copies of the traces for a PR body.

## Not covered

- Dolphin, Nautilus and Caja menus were not driven. They call the same `.kde`/`.gnome` scripts, which were run directly.
- No .deb was built. On Debian the script was copied over the packaged file.
- The kdialog progress bar path is unchanged and was not retested.

Models used: patch and tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
