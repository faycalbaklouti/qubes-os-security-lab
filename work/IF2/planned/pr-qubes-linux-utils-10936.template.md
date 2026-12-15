Title: qrexec-lib: name the refused symlink, not its target [bug:low]
Repository: QubesOS/qubes-linux-utils (base: main 3272160ced6ab83cdb43549c19b9e0c049f52e13)
Branch: fix-unpack-refused-symlink-name (one commit, c90625c5d555b619235c5febe8c2dc0f0bd1ce78)
---8<--- PR body below this line ---8<---
When the receiving qube refuses a symbolic link, the sender's error names the link's target instead of the link. In QubesOS/qubes-issues#10936 a dom0 `qvm-copy-to-vm` of a home directory stopped with:

    Cannot verify that link at "/home/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy

That path is a regular file and was copied fine. The refused link was a shortcut pointing to it with an absolute path, so the message didn't help find it.

`process_one_file_link()` sends the target back as the failing file's name, while `wait_for_result()` in `pack.c` prints that name as the link's location. This sends the link's own path. The copy is still refused; only the message changes.

dom0, `qvm-copy-to-vm` of a tree where `user/Desktop/Terminal.desktop` is an absolute symlink to `user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop`:

| Receiving qube's qubes-utils-libs | Message | Exit status |
|---|---|---|
| 4.3.19-1.fc44 (official) | `Cannot verify that link at "/tmp/if2-t10936/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy` | 67 |
| 4.3.20, release4.3 built unchanged | same | 67 |
| 4.3.20 + this patch | `Cannot verify that link at "user/Desktop/Terminal.desktop" would not be broken by copy` | 67 |

Tested in a nested Qubes OS 4.3.2 lab (KSM on at L0) with RPMs built from release4.3 (`unpack.c` is identical on main), installed in the receiving qube and then in its fedora-44-xfce template. Allowed symlinks still copy from dom0 and between qubes, and `make -C qrexec-lib check` passes. The "(error type: ...)" suffix in dom0's own error dialog comes from `qfile-dom0-agent` and isn't changed here. Not tested: a Debian receiver (built from the same `unpack.c`). Full record: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/{SHA}/proofs/QubesOS__qubes-issues__10936/README.md)

{TRACE:Before: receiving qube with qubes-utils-libs 4.3.20 built from release4.3=QubesOS__qubes-issues__10936/logs/10936-before-stock-4.3.20.log}

{TRACE:After: 4.3.20 + this patch, installed in the template=QubesOS__qubes-issues__10936/logs/10936-after-fix-template.log}

{TRACE:Regression: copies that should still work (VM to VM, and dom0 to VM in R5)=QubesOS__qubes-issues__10936/logs/regression.log}

Fixes QubesOS/qubes-issues#10936

Written with AI assistance.
