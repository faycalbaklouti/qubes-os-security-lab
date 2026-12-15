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

![After: the error dialog in front of Thunar](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/c5681caf5800eb3e592ca97fe99f939a31dd7141/proofs/QubesOS__qubes-issues__10621/shots/10621-after-02-after-click.png)

Tested in a nested Qubes OS 4.3.2 lab (KSM on at L0) with RPMs built from release4.3 plus this commit (the script is identical on main), installed in a fedora-44-xfce template. The move, `.kde` (with and without kdialog) and Debian 13 entry points show the same message, and a refused move leaves the file in place. A normal copy through the dom0 prompt, a move, a file name with a tab (the `+allow-all-names` path) and a directory with a relative symlink still work. Not driven: the Dolphin, Nautilus and Caja menus themselves (they run the same scripts); on Debian the script was copied over the packaged one rather than built as a .deb. Full record with all screenshots: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c5681caf5800eb3e592ca97fe99f939a31dd7141/proofs/QubesOS__qubes-issues__10621/README.md)

<details><summary>Before: official qubes-core-agent 4.3.48-1.fc44</summary>

```
## 2026-12-12T23:57:15Z #10621 before-run setup host=<lab-host> host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a
+ cat /proc/sys/kernel/random/boot_id
d8264459-699d-4b83-a82c-787e04527ee8
+ pgrep -a qubes-guid
+ grep -E e2e-if2
+ cut -c1-150
8446 /usr/bin/qubes-guid -N e2e-if2-src -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -C /var/run/qubes/guid-conf.7 -d
8735 /usr/bin/qubes-guid -N e2e-if2-dst -c 0x3465a4 -i /usr/share/icons/hicolor/128x128/devices/appvm-blue.png -l 6 -q -C /var/run/qubes/guid-conf.8 -
+ qvm-run -p -u user e2e-if2-src 'cat /proc/sys/kernel/random/boot_id; cd ~ && rm -f foo && ln -s /dev/null foo && printf "hello from e2e-if2-src\n" > regular.txt && ls -la ~ | grep -E " foo| regular"; rpm -q qubes-core-agent qubes-core-agent-thunar; sha256sum /usr/lib/qubes/qvm-copy-to-vm.gnome'
6a036c2c-ed48-41c3-81c2-48c0152a58f2
lrwxrwxrwx.  1 user user    9 Dec 12 23:57 foo -> /dev/null
-rw-r--r--.  1 user user   23 Dec 12 23:57 regular.txt
qubes-core-agent-4.3.48-1.fc44.x86_64
qubes-core-agent-thunar-4.3.48-1.fc44.x86_64
b9f06eff1a69b84c586345f90e96217cfb8c003f1651a8489351522c74b43176  /usr/lib/qubes/qvm-copy-to-vm.gnome
+ qvm-run -q -u user e2e-if2-src 'thunar /home/user >/dev/null 2>&1 &'
+ sleep 12
+ sudo -u user DISPLAY=:0 xdotool search --name e2e-if2-src getwindowname %@ getwindowgeometry %@
+ head -12
## 2026-12-12T23:58:29Z right-click foo
## 2026-12-12T23:58:51Z click 'Copy to other qube' (stock qubes-core-agent-4.3.48-1.fc44)
dom0 journal qrexec/policy since click:
(end journal)
Ethernet network connection ___Wired connection 1___ active
NetworkManager Applet
qrexec-policy-agent
qubes-app-menu
qubes-device-agent
qui-clipboard
qui-devices
qui-disk-space
qui-domains
qui-updates
Thunar
user - Thunar
VMapp command
xdg-desktop-portal-gtk
xfce-polkit
xfsettingsd
xfwm4
Xfwm4
shot 10621-before-02-after-click 2026-12-12T23:59:00Z 65679B
## 2026-12-12T23:59:00Z same action from a script, stderr kept for the record
exit status: 1
stderr was: qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"
no zenity process
```

</details>

<details><summary>After: 4.3.48 + this patch</summary>

```
## 2026-12-13T00:14:26Z #10621 Thunar after-run (patched qubes-core-agent-4.3.48-1.if2.1fix.fc44 in the template) host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a
dom0 boot_id d8264459-699d-4b83-a82c-787e04527ee8
62410d75-2600-47fe-9e93-f185e00c9418
qubes-core-agent-4.3.48-1.if2.1fix.fc44.x86_64
qubes-core-agent-thunar-4.3.48-1.if2.1fix.fc44.x86_64
zenity-4.2.2-1.fc44.x86_64
5e68bc58508b8b83b0dc57c8480fde211bab3f2a61b67235b0a1384ca101be2f  /usr/lib/qubes/qvm-copy-to-vm.gnome
lrwxrwxrwx. 1 user user 9 Dec 12 23:57 /home/user/foo -> /dev/null
shot 10621-after-01-context-menu 2026-12-13T00:14:31Z 83504B
## 2026-12-13T00:14:46Z click 'Copy to other qube' (patched qubes-core-agent-4.3.48-1.if2.1fix.fc44)
dom0 journal qrexec/policy since click:
(end journal)
1215 zenity --error --no-markup --text=qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"
shot 10621-after-02-after-click 2026-12-13T00:14:55Z 78290B
## 2026-12-13T00:15:15Z click OK on the dialog
no zenity process
## 2026-12-13T00:15:18Z same action from a script (dialog closed by a timer after 6 s), exit status and stderr kept
exit status: 1
stderr was: qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"
Unrecognized value "gl-disable". Try GDK_DEBUG=help
Unrecognized value "vulkan-disable". Try GDK_DEBUG=help
Terminated                 zenity --error --no-markup --text="$1"
```

</details>

<details><summary>Regression: move, unsafe-name file, directory with a symlink</summary>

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

Fixes QubesOS/qubes-issues#10621

Written with AI assistance.
