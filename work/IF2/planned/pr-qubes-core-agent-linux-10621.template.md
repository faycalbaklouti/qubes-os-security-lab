Title: qvm-copy-to-vm.gnome: show qubes-fs-tree-check errors in a dialog [bug:mid]
Repository: QubesOS/qubes-core-agent-linux (base: main 573c5c057134b6966c2d507e671d7f55dfbd5e1b)
Branch: fix-filecopy-gui-tree-check-error (one commit, 6d3055a6ef3cadc9662b796e39548c8078950d56)
---8<--- PR body below this line ---8<---
When "Copy to other qube" or "Move to other qube" is started from a file manager and `qubes-fs-tree-check` refuses a file, for example a symlink to `/dev/null`, nothing appears on screen. The script exits before dom0 is asked for a target and the error goes only to stderr, so the user isn't told that the file wasn't copied.

This shows the error in a zenity dialog (kdialog for the `.kde` entry point), as `qfile-agent` already does for errors later in the copy, and still prints it to stderr. With `--machine`, `qubes-fs-tree-check` prints only the size on success and only the error on failure, so one capture with `2>&1` covers both. The exit status 2 path (file names not safe for display) is unchanged.

Thunar on fedora-44-xfce, right-click `foo` (a symlink to `/dev/null`), "Copy to other qube":

| qubes-core-agent | On screen | Exit status |
|---|---|---|
| 4.3.48-1.fc44 | nothing, no qrexec call | 1 |
| 4.3.48 + this patch | `qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"` in a dialog, no qrexec call | 1 |

![After: the error dialog in front of Thunar](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/{SHA}/proofs/QubesOS__qubes-issues__10621/shots/10621-after-02-after-click.png)

Tested in a nested Qubes OS 4.3.2 lab (KSM on at L0) with RPMs built from release4.3 plus this commit (the script is identical on main), installed in a fedora-44-xfce template. The move, `.kde` (with and without kdialog) and Debian 13 entry points show the same message, and a refused move leaves the file in place. A normal copy through the dom0 prompt, a move, a file name with a tab (the `+allow-all-names` path) and a directory with a relative symlink still work. Not driven: the Dolphin, Nautilus and Caja menus themselves (they run the same scripts); on Debian the script was copied over the packaged one rather than built as a .deb. Full record with all screenshots: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/{SHA}/proofs/QubesOS__qubes-issues__10621/README.md)

{TRACE:Before: official qubes-core-agent 4.3.48-1.fc44=QubesOS__qubes-issues__10621/logs/10621-before.log}

{TRACE:After: 4.3.48 + this patch=QubesOS__qubes-issues__10621/logs/10621-after.log}

{TRACE:Regression: move, unsafe-name file, directory with a symlink=QubesOS__qubes-issues__10621/logs/regression.log}

Fixes QubesOS/qubes-issues#10621

Written with AI assistance.
