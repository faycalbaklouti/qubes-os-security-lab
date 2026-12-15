# QubesOS/qubes-issues#10936: the "would not be broken by copy" error now names the symlink

When the receiving qube refuses a symbolic link, the sender's error showed the link's **target** as if it were the
link, so it pointed at a regular file that was copied fine. With the patch it shows the link's own path. The copy is
still refused (exit status 67) in every case; only the name in the message changes.

| Receiving qube's `qubes-utils-libs` | dom0 `qvm-copy-to-vm e2e-if2-dst user` prints | Exit status |
|---|---|---|
| 4.3.19-1.fc44 (official package) | `Cannot verify that link at "/tmp/if2-t10936/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy` | 67 |
| 4.3.20, stock build of release4.3 | same as above | 67 |
| 4.3.20 + patch (installed in the qube's root, then in its template) | `Cannot verify that link at "user/Desktop/Terminal.desktop" would not be broken by copy` | 67 |

The copied tree mirrors the report: `user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop`
is a regular file and `user/Desktop/Terminal.desktop` is a symlink to it with an absolute target, which the receiver
refuses.

Screenshots of dom0's own "File copy/move error" dialog for the same command started from dom0's desktop session
(full lab screen, QMP screendump): before `shots/10936-before-stock-4.3.20-dom0-dialog.png`, after
`shots/10936-after-fix-4.3.20-dom0-dialog.png`. The "(error type: No such file or directory)" suffix in that dialog
comes from dom0's `qfile-dom0-agent` 4.3.26, which formats `errno` after a `stat()` of `/usr/bin/kdialog`; this patch
does not touch it, and qubes-core-admin-linux `main` already saves `errno` first.

## Patch

qubes-linux-utils, `qrexec-lib: name the refused symlink, not its target`, one line in `qrexec-lib/unpack.c`
(`patch/qubes-linux-utils-fix-unpack-refused-symlink-name.patch`): commit `c90625c5d555` on `main` `3272160ced6a`.
The lab packages were built from the same commit cherry-picked on `release4.3` `252cbdb` (`460d4ee37e3a`);
`unpack.c` and `pack.c` are identical on `release4.3` and `main`.

## Environment

- Nested Qubes OS 4.3.2 lab under QEMU/KVM (6 vCPU, 14 GiB) on an AWS host. **KSM is on at L0** (QEMU `mem-merge=on`).
  Nothing here depends on timing or memory accounting.
- dom0: kernel 6.18.64-1.qubes.fc41, Xen 4.19.6-7, qubes-core-dom0 4.3.53, qubes-core-dom0-linux 4.3.26,
  qubes-core-qrexec-dom0 4.3.15, qubes-utils 4.3.19 (`logs/environment.log`).
- Receiving qube `e2e-if2-dst`: AppVM on a throwaway clone of fedora-44-xfce, kernel 6.18.64-1.fc41 (PVH), no network.
- Packages: `qubes-utils` 4.3.20 built with `rpmbuild` from the upstream spec in a Fedora 44 container, once from
  `release4.3` (`4.3.20-1.if2.0stock.fc44`) and once with the patch (`4.3.20-1.if2.1fix.fc44`); `logs/builds.log`.

## Runs (all in `logs/`)

| Log | What |
|---|---|
| `10936-before-official-4.3.19.log` | Official 4.3.19 receiver (dom0 side without a terminal, so dom0 also tries a dialog and prints a Gtk display warning) |
| `10936-before-stock-4.3.20.log` | Stock 4.3.20 build in the receiver's root; dom0 side under `script(1)` (a real terminal) |
| `10936-after-fix-4.3.20-appvm-root.log` | Only `qubes-utils*` upgraded to the patched build in the receiver's root |
| `10936-after-fix-template.log` | Patched build installed in the template (the shipped path) |
| `10936-gui-*.log` | The same command from dom0's desktop session (dialog screenshots) |
| `regression.log` (R5) | dom0 to VM copy of a tree with a relative in-tree symlink: exit 0, link recreated |
| `regression.log` (R2-R4), `regression-gui.log` | VM to VM move, directory with a relative symlink, unsafe-name file, and a normal copy through the dom0 prompt, all received by the patched library |
| `unit-tests-qrexec-lib.log` | `make -C qrexec-lib check` (validator tests, `-Wall -Wextra -Werror`): exit 0 on `main` and on the branch |

Command, run in dom0 as `user`:

```
T=/tmp/if2-t10936; mkdir -p $T/user/.local/share/applications $T/user/Desktop
printf '[Desktop Entry]\nName=Terminal\n' > $T/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop
ln -s $T/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop $T/user/Desktop/Terminal.desktop
cd $T && qvm-copy-to-vm e2e-if2-dst user
```

## Not covered

- A Debian receiver (`libqubes-rpc-filecopy2`) was not rebuilt; it is built from the same `unpack.c`.
- Only Linux senders were exercised (dom0's `qfile-dom0-agent`; VM `qfile-agent` in the regression runs).
