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

Tested in a nested Qubes OS 4.3.2 lab (KSM on at L0) with RPMs built from release4.3 (`unpack.c` is identical on main), installed in the receiving qube and then in its fedora-44-xfce template. Allowed symlinks still copy from dom0 and between qubes, and `make -C qrexec-lib check` passes. The "(error type: ...)" suffix in dom0's own error dialog comes from `qfile-dom0-agent` and isn't changed here. Not tested: a Debian receiver (built from the same `unpack.c`). Full record: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b8394ac44f0f8b35c1be447eccd3ff7b083c4c58/proofs/QubesOS__qubes-issues__10936/README.md)

<details><summary>Before: receiving qube with qubes-utils-libs 4.3.20 built from release4.3</summary>

```
## 2026-12-13T00:04:42Z #10936 run 'before-stock-4.3.20' host=<lab-host> host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a
dom0 boot_id d8264459-699d-4b83-a82c-787e04527ee8
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
qubes-utils-libs-4.3.19-1.fc41.x86_64
--- receiver e2e-if2-dst:
qubes-utils-libs-4.3.20-1.if2.0stock.fc44.x86_64
qubes-core-agent-4.3.48-1.fc44.x86_64
dae9ddf5329844b121a4def56b5f837c2fcb2e53cefd0263443d40db068db36a  /usr/lib64/libqubes-rpc-filecopy.so.2
--- dom0, as user in a terminal:
d user 
d user/Desktop 
d user/.local 
d user/.local/share 
d user/.local/share/applications 
f user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop 
l user/Desktop/Terminal.desktop /tmp/if2-t10936/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop
$ qvm-copy-to-vm e2e-if2-dst user
Cannot verify that link at "/tmp/if2-t10936/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy

(zenity:9185): Gtk-WARNING **: 00:04:44.308: Failed to open display
exit status: 67
--- what arrived in the receiver:
d . 
d ./user 
d ./user/Desktop 
```

</details>

<details><summary>After: 4.3.20 + this patch, installed in the template</summary>

```
## 2026-12-13T00:20:32Z #10936 run 'after-fix-template' host=<lab-host> host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a
dom0 boot_id d8264459-699d-4b83-a82c-787e04527ee8
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
qubes-utils-libs-4.3.19-1.fc41.x86_64
--- receiver e2e-if2-dst:
qubes-utils-libs-4.3.20-1.if2.1fix.fc44.x86_64
qubes-core-agent-4.3.48-1.if2.1fix.fc44.x86_64
ecfe7260071def91c3f6ac307dcb020264e62d463906f3c560166feea110640c  /usr/lib64/libqubes-rpc-filecopy.so.2
--- dom0, as user in a terminal:
d user 
d user/Desktop 
d user/.local 
d user/.local/share 
d user/.local/share/applications 
f user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop 
l user/Desktop/Terminal.desktop /tmp/if2-t10936/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop
$ qvm-copy-to-vm e2e-if2-dst user
Cannot verify that link at "user/Desktop/Terminal.desktop" would not be broken by copy

(zenity:13052): Gtk-WARNING **: 00:21:05.107: Failed to open display
exit status: 67
--- what arrived in the receiver:
d . 
d ./user 
d ./user/Desktop 
```

</details>

<details><summary>Regression: copies that should still work (VM to VM, and dom0 to VM in R5)</summary>

```
## 2026-12-13T00:15:33Z regression run host=<lab-host> host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a
dom0 boot_id d8264459-699d-4b83-a82c-787e04527ee8
--- test policy /etc/qubes/policy.d/30-if2-test.policy:
qubes.Filecopy * e2e-if2-src @default allow target=e2e-if2-dst
e2e-if2-src boot_id 62410d75-2600-47fe-9e93-f185e00c9418
qubes-core-agent-4.3.48-1.if2.1fix.fc44.x86_64
qubes-utils-libs-4.3.20-1.if2.1fix.fc44.x86_64
5e68bc58508b8b83b0dc57c8480fde211bab3f2a61b67235b0a1384ca101be2f  /usr/lib/qubes/qvm-copy-to-vm.gnome
ecfe7260071def91c3f6ac307dcb020264e62d463906f3c560166feea110640c  /usr/lib64/libqubes-rpc-filecopy.so.2
e2e-if2-dst boot_id 702ea16e-41e7-4408-8b4f-ce4263aa0f18
qubes-core-agent-4.3.48-1.if2.1fix.fc44.x86_64
qubes-utils-libs-4.3.20-1.if2.1fix.fc44.x86_64
5e68bc58508b8b83b0dc57c8480fde211bab3f2a61b67235b0a1384ca101be2f  /usr/lib/qubes/qvm-copy-to-vm.gnome
ecfe7260071def91c3f6ac307dcb020264e62d463906f3c560166feea110640c  /usr/lib64/libqubes-rpc-filecopy.so.2

=== R2 move a regular file with qvm-actions.sh move (Thunar Move to other qube command)
f721166071c491fd38ac82a8432ecc349f39f537a969054ab2c8d3175c731e7e  moveme.txt
Unrecognized value "gl-disable". Try GDK_DEBUG=help
Unrecognized value "vulkan-disable". Try GDK_DEBUG=help
exit status: 0
ls: cannot access 'moveme.txt': No such file or directory
f721166071c491fd38ac82a8432ecc349f39f537a969054ab2c8d3175c731e7e  /home/user/QubesIncoming/e2e-if2-src/moveme.txt

=== R3 file name that is not safe for display (exit status 2 path, qubes.Filecopy+allow-all-names)
2
fs-tree-check exit status: 2
Unrecognized value "gl-disable". Try GDK_DEBUG=help
Unrecognized value "vulkan-disable". Try GDK_DEBUG=help
copy exit status: 0
no zenity process
qrexec: qubes.Filecopy+allow-all-names: e2e-if2-src -> @default: allowed to e2e-if2-dst
moveme.txt
tab\tname.txt

=== R4 directory with a relative symlink inside it
exit status: 0
d . 
d ./sub 
f ./sub/f.txt 
l ./link sub/f.txt
data

=== R5 dom0 to VM copy with a relative in-tree symlink (receiver library path that succeeds)
exit status: 0
d . 
d ./.local 
d ./.local/share 
d ./.local/share/applications 
d ./Desktop 
f ./.local/share/applications/t.desktop 
l ./Desktop/Terminal.desktop ../.local/share/applications/t.desktop
[Desktop Entry]
Name=Terminal

test policy removed: ls: cannot access '/etc/qubes/policy.d/30-if2-test.policy': No such file or directory
```

</details>

Fixes QubesOS/qubes-issues#10936

Written with AI assistance.
