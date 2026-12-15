# qubes-issues#10936: with the patch, the "would not be broken by copy" error names the symlink

The error on the sending side names the target of a symbolic link as if it were the link, when the receiving qube refuses the link. So it points at a regular file that was copied fine. With the patch it names the link itself.

The copy is still refused in every case, with exit status 67. Only the name in the message changes. The test copied a tree from dom0 to a qube on Qubes OS 4.3.2, which ran inside QEMU/KVM. The logs are in [`logs/`](logs/).

Issue: [QubesOS/qubes-issues#10936](https://github.com/QubesOS/qubes-issues/issues/10936). Pull request: [QubesOS/qubes-linux-utils#157](https://github.com/QubesOS/qubes-linux-utils/pull/157), opened on 13 December 2026. Its diff equals the patch file in this folder.

## Result

The copied tree mirrors the report. `user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop` is a regular file. `user/Desktop/Terminal.desktop` is a symlink to it with an absolute target, which the receiver refuses.

| `qubes-utils-libs` in the receiving qube | Path that the error names | Exit status |
|---|---|---|
| 4.3.19-1.fc44, official package | the target of the link | 67 |
| 4.3.20, stock build of release4.3 | the target of the link | 67 |
| 4.3.20 + patch | the link | 67 |

With the first two, the command in dom0 prints `Cannot verify that link at "/tmp/if2-t10936/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy`.

With the patch it prints `Cannot verify that link at "user/Desktop/Terminal.desktop" would not be broken by copy`. The patched build was installed first in the root of the qube, then in its template.

The same command was also started from the dom0 desktop session, which shows its own "File copy/move error" dialog.

![Stock 4.3.20: the dom0 dialog names the path of the regular file](shots/10936-before-stock-4.3.20-dom0-dialog.png)

Stock 4.3.20. The dialog names the regular file under `.local/share/applications`.

![With the patch: the dom0 dialog names user/Desktop/Terminal.desktop](shots/10936-after-fix-4.3.20-dom0-dialog.png)

With the patch. The dialog names the symlink, `user/Desktop/Terminal.desktop`.

Both screenshots are QMP screendumps of the full screen. The dialog ends with "(error type: No such file or directory)". That suffix comes from `qfile-dom0-agent` 4.3.26 in dom0. It calls `stat()` on `/usr/bin/kdialog` first. Only then does it format `errno`. This patch does not touch it, and qubes-core-admin-linux `main` already saves `errno` first.

## Command

Run in dom0 as `user`. The last line names the receiving qube.

```sh
T=/tmp/if2-t10936; mkdir -p $T/user/.local/share/applications $T/user/Desktop
printf '[Desktop Entry]\nName=Terminal\n' > $T/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop
ln -s $T/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop $T/user/Desktop/Terminal.desktop
cd $T && qvm-copy-to-vm e2e-if2-dst user
```

## Patch

The patch is for qubes-linux-utils: `qrexec-lib: name the refused symlink, not its target`. It changes one line in `qrexec-lib/unpack.c`. The file is [`patch/qubes-linux-utils-fix-unpack-refused-symlink-name.patch`](patch/qubes-linux-utils-fix-unpack-refused-symlink-name.patch).

- The change is commit `c90625c5d555`, on top of main at `3272160ced6a`. The pull request carries the same change as commit `3f04e1ca55a1`.
- The test packages were built from the same commit, cherry-picked on `release4.3` at `252cbdb`. That commit is `460d4ee37e3a`.
- `unpack.c` and `pack.c` are identical on release4.3 and main.

## Files

All logs are in [`logs/`](logs/).

- [`10936-before-official-4.3.19.log`](logs/10936-before-official-4.3.19.log): the official 4.3.19 receiver. The dom0 side ran without a terminal, so dom0 also tries a dialog and prints a Gtk display warning.
- [`10936-before-stock-4.3.20.log`](logs/10936-before-stock-4.3.20.log): the stock 4.3.20 build in the root of the receiver. The dom0 side ran under `script(1)`, a real terminal.
- [`10936-after-fix-4.3.20-appvm-root.log`](logs/10936-after-fix-4.3.20-appvm-root.log): only `qubes-utils*` upgraded to the patched build, in the root of the receiver.
- [`10936-after-fix-template.log`](logs/10936-after-fix-template.log): the patched build installed in the template, which is the shipped path.
- [`10936-gui-before-stock-4.3.20.log`](logs/10936-gui-before-stock-4.3.20.log) and [`10936-gui-after-fix-4.3.20.log`](logs/10936-gui-after-fix-4.3.20.log): the same command from the dom0 desktop session, for the dialog screenshots.
- [`regression.log`](logs/regression.log) (R5): a copy from dom0 to a qube of a tree with a relative in-tree symlink. Exit 0, link recreated.
- [`regression.log`](logs/regression.log) (R2-R4) and [`regression-gui.log`](logs/regression-gui.log): a move between qubes, a directory with a relative symlink, a file with an unsafe name, and a normal copy through the dom0 prompt. The patched library received all of them.
- [`unit-tests-qrexec-lib.log`](logs/unit-tests-qrexec-lib.log): the validator tests, run with `make -C qrexec-lib check`. They build with `-Wall -Wextra -Werror` and exit 0 on main and on the branch.

## Environment

- Qubes OS 4.3.2 inside QEMU/KVM (6 vCPU, 14 GiB) on an Amazon EC2 host.
- KSM was on at the outer host, with QEMU `mem-merge=on`. Nothing here depends on timing or memory accounting.
- dom0: kernel 6.18.64-1.qubes.fc41, Xen 4.19.6-7, qubes-core-dom0 4.3.53, qubes-core-dom0-linux 4.3.26, qubes-core-qrexec-dom0 4.3.15 and qubes-utils 4.3.19 ([`logs/environment.log`](logs/environment.log)).
- Receiving qube: an app qube on a throwaway clone of fedora-44-xfce, with kernel 6.18.64-1.fc41 (PVH) and no network.
- Packages: `qubes-utils` 4.3.20, built with `rpmbuild` from the upstream spec in a Fedora 44 container. One build is from `release4.3`: `4.3.20-1.if2.0stock.fc44`. The other has the patch: `4.3.20-1.if2.1fix.fc44`. The build log is [`logs/builds.log`](logs/builds.log).

## Not covered

- A Debian receiver (`libqubes-rpc-filecopy2`) was not rebuilt. It is built from the same `unpack.c`.
- Only Linux senders were exercised: `qfile-dom0-agent` in dom0, and `qfile-agent` in a qube in the regression runs.

Models used: patch and tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
