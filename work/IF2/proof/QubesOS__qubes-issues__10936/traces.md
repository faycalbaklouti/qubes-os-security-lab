Full verbatim logs of the runs (terminal color codes removed). Raw files are in `logs/` next to this file.

<details><summary>Before: receiving qube with qubes-utils-libs 4.3.20 stock build (release4.3)</summary>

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

<details><summary>After: receiving qube with qubes-utils-libs 4.3.20 + patch, installed in the template</summary>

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

<details><summary>Regression: copies that should still work (VM to VM and dom0 to VM)</summary>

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

<details><summary>Unit tests: make -C qrexec-lib check on main and on the branch</summary>

```
== qubes-linux-utils main: make -C qrexec-lib check NO_REBUILD_TABLE=1
gcc -I. -g -O2 -Wall -Wextra -Werror -pie -fPIC -Wmissing-declarations -Wmissing-prototypes -UNDEBUG -std=gnu17 -MD -MP -MF validator-test.o.dep -c -o validator-test.o validator-test.c
libs=$(pkg-config --libs icu-uc) && gcc '-Wl,-rpath,$ORIGIN' -Wl,--no-undefined,--as-needed,-Bsymbolic -L . -o validator-test validator-test.o libqubes-pure.so.0 $libs
LD_LIBRARY_PATH=. ./validator-test
make exit status: 0
== qubes-linux-utils fix: make -C qrexec-lib check NO_REBUILD_TABLE=1
gcc -I. -g -O2 -Wall -Wextra -Werror -pie -fPIC -Wmissing-declarations -Wmissing-prototypes -UNDEBUG -std=gnu17 -MD -MP -MF validator-test.o.dep -c -o validator-test.o validator-test.c
libs=$(pkg-config --libs icu-uc) && gcc '-Wl,-rpath,$ORIGIN' -Wl,--no-undefined,--as-needed,-Bsymbolic -L . -o validator-test validator-test.o libqubes-pure.so.0 $libs
LD_LIBRARY_PATH=. ./validator-test
make exit status: 0
```

</details>
