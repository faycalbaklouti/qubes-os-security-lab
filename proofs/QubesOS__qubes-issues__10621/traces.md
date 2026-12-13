Full verbatim logs of the runs (terminal color codes removed). Raw files are in `logs/` next to this file.

<details><summary>Before: Thunar Copy to other qube on a symlink, official qubes-core-agent 4.3.48-1.fc44</summary>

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

<details><summary>After: the same with 4.3.48 + patch installed in the template</summary>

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

<details><summary>After: move, .kde (with and without kdialog) and Debian 13 entry points</summary>

```
## 2026-12-13T00:17:53Z .kde entry point on Fedora without kdialog installed (falls back to zenity)
package kdialog is not installed
1448 zenity --error --no-markup --text=qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"
exit status: 1
qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"
/usr/lib/qubes/qvm-copy-to-vm.kde: line 69: type: kdialog: not found
Terminated                 zenity --error --no-markup --text="$1"
## 2026-12-13T00:17:59Z Debian 13: throwaway qube on debian-13-xfce, patched script copied over the packaged one in its root (not persistent)
e2e-if2-deb: non-existent!
53bfda7c-067b-4f61-9251-2fc864115e11
13.8
libqubes-rpc-filecopy2	4.3.19+deb13u1
qubes-core-agent	4.3.48-1+deb13u1
qubes-core-agent-thunar	4.3.48-1+deb13u1
zenity	4.1.90-1
f316db2028694c956af6821f95c02184ed0b16371370ac5ad7718afcf62bd5e5  /usr/lib/qubes/qvm-copy-to-vm.gnome
0958b35005d4af9033d16d2847f4e623abc0f96dfa5684b405b38caf2cbdf5e2  /srv/e2e/if2/patched-qvm-copy-to-vm.gnome
0958b35005d4af9033d16d2847f4e623abc0f96dfa5684b405b38caf2cbdf5e2  /usr/lib/qubes/qvm-copy-to-vm.gnome
-rwxr-xr-x 1 root root 3017 Dec 13 00:18 /usr/lib/qubes/qvm-copy-to-vm.gnome
lrwxrwxrwx 1 root root   20 Sep 15 15:21 /usr/lib/qubes/qvm-copy-to-vm.kde -> qvm-copy-to-vm.gnome
## 2026-12-13T00:18:42Z Debian 13: Copy to other qube command on a symlink to /dev/null (the dialog is left open for the screenshot)
lrwxrwxrwx 1 user user 9 Dec 13 00:18 foo -> /dev/null
965 zenity --error --no-markup --text=qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"
shot 10621-after-debian13-dialog 2026-12-13T00:18:53Z 81419B
## 2026-12-13T00:19:47Z close the Debian dialog (OK), stop the Debian qube
2026-12-13 00:20:00.718 qrexec-client[12415]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-13 00:20:00.718 qrexec-client[12415]: qrexec-client.c:408:main: qrexec connection timeout
## 2026-12-13T00:20:26Z install kdialog into the throwaway template e2e-if2-f44 (updates proxy)
>>> Scriptlet output:
>>> Created symlink '/etc/systemd/system/graphical.target.wants/switcheroo-control.service' → '/usr/lib/systemd/system/switcheroo-control.service'.
>>> 
kdialog-26.08.3-1.fc44.x86_64
qubes-core-agent-4.3.48-1.if2.1fix.fc44.x86_64
started
## 2026-12-13T00:24:10Z .kde entry point with kdialog installed (dialog left open for the screenshot)
kdialog-26.08.3-1.fc44.x86_64
qubes-core-agent-4.3.48-1.if2.1fix.fc44.x86_64
lrwxrwxrwx. 1 user user  9 Dec 12 23:57 /home/user/foo -> /dev/null
lrwxrwxrwx. 1 root root 20 Dec 13 00:02 /usr/lib/qubes/qvm-copy-to-vm.kde -> qvm-copy-to-vm.gnome
803 kdialog --error qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"
no zenity process
shot 10621-after-kde-kdialog 2026-12-13T00:24:27Z 47527B
## 2026-12-13T00:24:42Z click OK on the kdialog, then the .kde entry point from a script (dialog closed by a timer after 5 s)
no kdialog process
exit status: 1
stderr: qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"
Terminated                 kdialog --error "$1"
## 2026-12-13T00:25:19Z refused move: qvm-move-to-vm.gnome on the symlink (dialog closed by a timer after 5 s); the source must stay
lrwxrwxrwx. 1 user user 9 Dec 12 23:57 foo -> /dev/null
1032 zenity --error --no-markup --text=qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"
exit status: 1
qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"
Terminated                 zenity --error --no-markup --text="$1"
lrwxrwxrwx. 1 user user 9 Dec 12 23:57 foo -> /dev/null
```

</details>

<details><summary>Regression: copy through the dom0 prompt in Thunar</summary>

```
## 2026-12-13T00:16:10Z normal-use GUI regression: Thunar Copy to other qube on regular.txt, default ask policy, patched template
no test policy present
31:qubes.Filecopy          *           @anyvm          @anyvm      ask
2e11e0a6fbd3ff9b9b9b9a5042d89abb6e5896dc83db877d26869c744c172cca  /home/user/regular.txt
shot regression-gui-01-menu 2026-12-13T00:16:14Z 80514B
## 2026-12-13T00:16:26Z menu opened on foo by mistake (icons moved); Escape, then right-click regular.txt
shot regression-gui-01-menu 2026-12-13T00:16:30Z 82731B
## 2026-12-13T00:16:40Z click 'Copy to other qube' on regular.txt
shot regression-gui-02-prompt 2026-12-13T00:16:46Z 91338B
## 2026-12-13T00:16:57Z type target e2e-if2-dst in the prompt
shot regression-gui-03-target-typed 2026-12-13T00:16:59Z 90029B
## 2026-12-13T00:17:11Z select completion, click OK
qrexec: qubes.Filecopy+: e2e-if2-src -> @default: allowed to e2e-if2-dst
2e11e0a6fbd3ff9b9b9b9a5042d89abb6e5896dc83db877d26869c744c172cca  /home/user/QubesIncoming/e2e-if2-src/regular.txt
no zenity process
shot regression-gui-04-done 2026-12-13T00:17:21Z 67969B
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

<details><summary>ShellCheck with the CI command on main and on the branch</summary>

```
== Fedora release 44 (Forty Four); version: 0.11.0
== qubes-core-agent-linux main: CI shellcheck over 113 scripts
shellcheck clean
qvm-copy-to-vm.gnome: clean
== qubes-core-agent-linux fix: CI shellcheck over 113 scripts
shellcheck clean
qvm-copy-to-vm.gnome: clean
```

</details>
