# Traces for qubes-linux-utils#156 (revised), ready to fold into the PR body

<details><summary>Setup: packages and library hashes of every test qube</summary>

```text
== 2026-12-15T14:50:06Z host <bare-metal-A> boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd ksm 0 xen 4.19.6 dom0 kernel 6.18.66-2.qubes.fc41.x86_64
qubes-utils-libs-4.3.19-1.fc41.x86_64
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
qubes-core-admin-client-4.3.36-1.fc41.noarch
zlib-ng-compat-2.2.3-2.fc41.x86_64
qubes.Filecopy * @tag:test @tag:test allow
098330b5fd87bda03fd038b24e40e9a15a085d50c86141e82787f033b76d2954  /root/test/rpms/qubes-utils-libs-4.3.19-1.fc41.luw2both.x86_64.rpm
5a934d09b3160673e8a97c31800e1677cc627bf06dd43f9105fa4e8e85bfa241  /root/test/rpms/qubes-utils-libs-4.3.19-1.fc44.luw2both.x86_64.rpm
b0d6a12de8a42eafafa06c29eb8c92b9e949863d08eb8781685a250c983cb5bc  /root/test/rpms/qubes-utils-libs-4.3.19-1.fc44.luw2crc.x86_64.rpm
6500a812cd0ca354d3aef5155d2e2f2d4f4420aea03468419b95d063cf35b641  /root/test/rpms/qubes-utils-libs-4.3.19-1.fc44.luw2rev.x86_64.rpm
== template clones with one locally built qubes-utils-libs each
test-t-crc: qubes-utils-libs-4.3.19-1.fc44        ########################################
test-t-crc: qubes-utils-libs-4.3.19-1.fc44.luw2crc.x86_64
test-t-crc: e0fd0b80ae52ada5a016e5ca5f09658140d03932c4369a829c2fe15b1adbe9b1  /usr/lib64/libqubes-rpc-filecopy.so.2
test-t-crc: 	libqubes-pure.so.0 => /lib64/libqubes-pure.so.0 (0x00007caaf1313000)
test-t-crc: 	libz.so.1 => /lib64/libz.so.1 (0x00007caaf12e9000)
test-t-both: qubes-utils-libs-4.3.19-1.fc44        ########################################
test-t-both: qubes-utils-libs-4.3.19-1.fc44.luw2both.x86_64
test-t-both: ffee268bb80ffb262cae131cba10c5d21c3baa8c679ef91d40917e0908ffc601  /usr/lib64/libqubes-rpc-filecopy.so.2
test-t-both: 	libqubes-pure.so.0 => /lib64/libqubes-pure.so.0 (0x00007191560b6000)
test-t-both: 	libz.so.1 => /lib64/libz.so.1 (0x000071915608c000)
test-t-rev: qubes-utils-libs-4.3.19-1.fc44        ########################################
test-t-rev: qubes-utils-libs-4.3.19-1.fc44.luw2rev.x86_64
test-t-rev: 3dd6ccabf1395cb2791faf6458a1ebbb5950ab788876fc924143a1e578f9861b  /usr/lib64/libqubes-rpc-filecopy.so.2
test-t-rev: 	libqubes-pure.so.0 => /lib64/libqubes-pure.so.0 (0x0000714c5ef91000)
free_memory before start: 15937 MB
test-s1: template fedora-44-xfce qubes-utils-libs-4.3.19-1.fc44.x86_64 e9ed46ba02597baa 
test-s2: template fedora-44-xfce qubes-utils-libs-4.3.19-1.fc44.x86_64 e9ed46ba02597baa 
test-c1: template test-t-crc qubes-utils-libs-4.3.19-1.fc44.luw2crc.x86_64 e0fd0b80ae52ada5 
test-c2: template test-t-crc qubes-utils-libs-4.3.19-1.fc44.luw2crc.x86_64 e0fd0b80ae52ada5 
test-b1: template test-t-both qubes-utils-libs-4.3.19-1.fc44.luw2both.x86_64 ffee268bb80ffb26 
test-b2: template test-t-both qubes-utils-libs-4.3.19-1.fc44.luw2both.x86_64 ffee268bb80ffb26 
test-r1: template test-t-rev qubes-utils-libs-4.3.19-1.fc44.luw2rev.x86_64 3dd6ccabf1395cb2 
test-r2: template test-t-rev qubes-utils-libs-4.3.19-1.fc44.luw2rev.x86_64 3dd6ccabf1395cb2 
== other domains running on the host during the test
Domain-0 6 vcpus
other-test-qube-2 2 vcpus
other-test-qube-1 4 vcpus
other-test-qube-1-dm 1 vcpus
other-test-qube-3 2 vcpus
other-test-qube-4 2 vcpus
```

</details>

<details><summary>Before and after: 512 MiB copies, 5 interleaved rounds per arm</summary>

```text
== 512 MiB copy, 5 interleaved rounds (qube CPU = user+nice+system+irq+softirq jiffies/100 over the copy, whole qube)
crc-only round 1 c1->c2: exit=0 wall=0.97 s sender_cpu=0.57 s receiver_cpu=0.71 s sha256=match
both round 1 b1->b2: exit=0 wall=0.97 s sender_cpu=0.48 s receiver_cpu=0.60 s sha256=match
reverted round 1 r1->r2: exit=0 wall=2.11 s sender_cpu=1.93 s receiver_cpu=1.93 s sha256=match
stock->both round 1 s1->b2: exit=0 wall=1.95 s sender_cpu=2.32 s receiver_cpu=1.25 s sha256=match
both->stock round 1 b1->s2: exit=0 wall=1.73 s sender_cpu=0.45 s receiver_cpu=1.64 s sha256=match
stock round 1 s1->s2: exit=0 wall=1.82 s sender_cpu=1.60 s receiver_cpu=1.70 s sha256=match
both round 2 b1->b2: exit=0 wall=0.77 s sender_cpu=0.42 s receiver_cpu=0.61 s sha256=match
reverted round 2 r1->r2: exit=0 wall=1.79 s sender_cpu=1.55 s receiver_cpu=1.69 s sha256=match
stock->both round 2 s1->b2: exit=0 wall=1.63 s sender_cpu=2.39 s receiver_cpu=1.49 s sha256=match
both->stock round 2 b1->s2: exit=0 wall=2.18 s sender_cpu=0.53 s receiver_cpu=1.71 s sha256=match
stock round 2 s1->s2: exit=0 wall=2.06 s sender_cpu=1.64 s receiver_cpu=1.75 s sha256=match
crc-only round 2 c1->c2: exit=0 wall=1.67 s sender_cpu=0.57 s receiver_cpu=0.74 s sha256=match
reverted round 3 r1->r2: exit=0 wall=2.09 s sender_cpu=1.66 s receiver_cpu=1.74 s sha256=match
stock->both round 3 s1->b2: exit=0 wall=1.82 s sender_cpu=1.93 s receiver_cpu=0.97 s sha256=match
both->stock round 3 b1->s2: exit=0 wall=1.91 s sender_cpu=0.53 s receiver_cpu=1.63 s sha256=match
stock round 3 s1->s2: exit=0 wall=2.43 s sender_cpu=1.72 s receiver_cpu=1.78 s sha256=match
crc-only round 3 c1->c2: exit=0 wall=1.20 s sender_cpu=0.61 s receiver_cpu=0.73 s sha256=match
both round 3 b1->b2: exit=0 wall=1.66 s sender_cpu=0.50 s receiver_cpu=0.63 s sha256=match
stock->both round 4 s1->b2: exit=0 wall=2.57 s sender_cpu=1.74 s receiver_cpu=0.82 s sha256=match
both->stock round 4 b1->s2: exit=0 wall=2.71 s sender_cpu=0.60 s receiver_cpu=1.75 s sha256=match
stock round 4 s1->s2: exit=0 wall=2.46 s sender_cpu=1.64 s receiver_cpu=1.71 s sha256=match
crc-only round 4 c1->c2: exit=0 wall=1.21 s sender_cpu=0.63 s receiver_cpu=0.70 s sha256=match
both round 4 b1->b2: exit=0 wall=1.14 s sender_cpu=0.44 s receiver_cpu=0.55 s sha256=match
reverted round 4 r1->r2: exit=0 wall=2.02 s sender_cpu=1.60 s receiver_cpu=1.75 s sha256=match
both->stock round 5 b1->s2: exit=0 wall=2.05 s sender_cpu=0.51 s receiver_cpu=1.86 s sha256=match
stock round 5 s1->s2: exit=0 wall=2.03 s sender_cpu=1.53 s receiver_cpu=1.66 s sha256=match
crc-only round 5 c1->c2: exit=0 wall=1.21 s sender_cpu=0.62 s receiver_cpu=0.70 s sha256=match
both round 5 b1->b2: exit=0 wall=0.73 s sender_cpu=0.41 s receiver_cpu=0.57 s sha256=match
reverted round 5 r1->r2: exit=0 wall=1.79 s sender_cpu=1.79 s receiver_cpu=1.83 s sha256=match
stock->both round 5 s1->b2: exit=0 wall=1.66 s sender_cpu=2.35 s receiver_cpu=1.49 s sha256=match
```

</details>

<details><summary>Old sender into updated receivers, and an interrupted 2 GiB copy</summary>

```text
== 2026-12-15T15:23:51Z host <bare-metal-A> boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd ksm 0
== other domains running on the host during the test
Domain-0 6 vcpus
other-test-qube-2 2 vcpus
other-test-qube-1 4 vcpus
other-test-qube-1-dm 1 vcpus
other-test-qube-5 2 vcpus
a-disposable 1 vcpus
== stock sender into a stock, a checksum-only and a both receiver, 512 MiB, 5 interleaved rounds
stock->crc-only round 1 s1->c2: exit=0 wall=1.87 s sender_cpu=2.27 s receiver_cpu=1.32 s sha256=match
stock->both round 1 s1->b2: exit=0 wall=1.76 s sender_cpu=2.36 s receiver_cpu=1.52 s sha256=match
stock round 1 s1->s2: exit=0 wall=1.90 s sender_cpu=1.75 s receiver_cpu=1.76 s sha256=match
stock->both round 2 s1->b2: exit=0 wall=1.75 s sender_cpu=2.42 s receiver_cpu=1.58 s sha256=match
stock round 2 s1->s2: exit=0 wall=2.09 s sender_cpu=2.00 s receiver_cpu=2.01 s sha256=match
stock->crc-only round 2 s1->c2: exit=0 wall=1.77 s sender_cpu=2.53 s receiver_cpu=1.65 s sha256=match
stock round 3 s1->s2: exit=0 wall=1.90 s sender_cpu=1.97 s receiver_cpu=2.00 s sha256=match
stock->crc-only round 3 s1->c2: exit=0 wall=1.81 s sender_cpu=2.45 s receiver_cpu=1.51 s sha256=match
stock->both round 3 s1->b2: exit=0 wall=1.91 s sender_cpu=2.27 s receiver_cpu=1.48 s sha256=match
stock->crc-only round 4 s1->c2: exit=0 wall=1.62 s sender_cpu=2.30 s receiver_cpu=1.45 s sha256=match
stock->both round 4 s1->b2: exit=0 wall=1.63 s sender_cpu=2.27 s receiver_cpu=1.50 s sha256=match
stock round 4 s1->s2: exit=0 wall=1.83 s sender_cpu=1.81 s receiver_cpu=1.87 s sha256=match
stock->both round 5 s1->b2: exit=0 wall=1.86 s sender_cpu=2.32 s receiver_cpu=1.41 s sha256=match
stock round 5 s1->s2: exit=0 wall=1.86 s sender_cpu=1.70 s receiver_cpu=1.73 s sha256=match
stock->crc-only round 5 s1->c2: exit=0 wall=1.59 s sender_cpu=2.31 s receiver_cpu=1.44 s sha256=match
== interrupted copy of a 2 GiB file, sender killed after 0.5 s
-rw-r--r--. 1 user user 2147483648 Dec 15 15:12 /home/user/huge.bin
b2 used MiB before:     2
b1->b2 interrupted: exit of qvm-copy-to-vm: 0
b1->b2 interrupted: sent 0/2097152 KB
/usr/bin/qvm-copy-to-vm: line 112:   826 Killed                     "$scriptdir/qubes/qrexec-client-vm" --filter-escape-chars-stderr -- "$VM" "$service" "$scriptdir/qubes/qfile-agent" ${ignore_symlinks} -- "${SOURCE[@]}"
b2 after: total 8
b2 after: drwx------. 2 user user 4096 Dec 15 15:24 .
b2 after: drwx------. 3 user user 4096 Dec 15 15:24 ..
b2 after:     2
-rw-r--r--. 1 user user 2147483648 Dec 15 15:25 /home/user/huge.bin
s2 used MiB before:     2
s1->s2 interrupted: exit of qvm-copy-to-vm: 0
s1->s2 interrupted: sent 0/2097152 KB
/usr/bin/qvm-copy-to-vm: line 112:  3596 Killed                     "$scriptdir/qubes/qrexec-client-vm" --filter-escape-chars-stderr -- "$VM" "$service" "$scriptdir/qubes/qfile-agent" ${ignore_symlinks} -- "${SOURCE[@]}"
s2 after: total 8
s2 after: drwx------. 2 user user 4096 Dec 15 15:25 .
s2 after: drwx------. 3 user user 4096 Dec 15 15:25 ..
s2 after:     2
== done 2026-12-15T15:25:19Z
```

</details>

<details><summary>Regression: directory trees, qvm-move-to-vm, interrupted copy (512 MiB)</summary>

```text
== regression: directory tree with symlink, empty and 64 KiB boundary files, qvm-move, interrupted copy
b1->b2 tree: exit=0 digest=match symlink=f1 empty=0 x64k1=65537
b1->b2 move: exit=0 source-still-exists=no
b1->b2 move: received match
b1->b2 interrupted: exit=0
b1->b2 interrupted: left in receiver: 1
s1->b2 tree: exit=0 digest=match symlink=f1 empty=0 x64k1=65537
s1->b2 move: exit=0 source-still-exists=no
s1->b2 move: received match
s1->b2 interrupted: exit=0
s1->b2 interrupted: left in receiver: 0
b1->s2 tree: exit=0 digest=match symlink=f1 empty=0 x64k1=65537
b1->s2 move: exit=0 source-still-exists=no
b1->s2 move: received match
b1->s2 interrupted: exit=0
b1->s2 interrupted: left in receiver: 0
```

</details>

<details><summary>dom0 side: qvm-copy-to-vm and backup restore with the old and the updated dom0 library</summary>

```text
== dom0 side: dom0 qvm-copy-to-vm and backup restore, with dom0's own library and with the patched fc41 library
19c0bd62d5a35fd9d97a204eada421cb7155a418965306e995c7425fbd887829  /root/test/lib/libqubes-rpc-filecopy.so.2
10e62dc389e725b52abad4dc6329288f738f149232f8da96171186e2bd084fe2  /usr/lib64/libqubes-rpc-filecopy.so.2
loader without LD_LIBRARY_PATH: 	libqubes-rpc-filecopy.so.2 => /lib64/libqubes-rpc-filecopy.so.2 (0x00007d0d1b930000)
loader with LD_LIBRARY_PATH:    	libqubes-rpc-filecopy.so.2 => /root/test/lib/libqubes-rpc-filecopy.so.2 (0x000077a7b648a000) 	libz.so.1 => /lib64/libz.so.1 (0x000077a7b6260000) 
unpacker with LD_LIBRARY_PATH:  	libqubes-rpc-filecopy.so.2 => /root/test/lib/libqubes-rpc-filecopy.so.2 (0x000070b11f85b000) 	libz.so.1 => /lib64/libz.so.1 (0x000070b11f631000) 
dom0 (own library) -> both qube: exit=0 sha256=match
dom0 (patched library) -> stock qube: exit=0 sha256=match
dom0 (patched library) -> both qube: exit=0 sha256=match
backup of test-bk into b1: exit=0 
backup of test-bk into s1: exit=0 
restore --verify-only, tar2qfile in a both qube, dom0's own unpacker library: exit=0
    -------------+-------+----------------+-------+-------+
     test-bk | AppVM | fedora-44-xfce |     - |   red |
    
    qubesadmin.backup: -> Done.
restore --verify-only, tar2qfile in a both qube, dom0 unpacker with the patched library: exit=0
    -------------+-------+----------------+-------+-------+
     test-bk | AppVM | fedora-44-xfce |     - |   red |
    
    qubesadmin.backup: -> Done.
restore --verify-only, tar2qfile in a stock qube, dom0 unpacker with the patched library: exit=0
    -------------+-------+----------------+-------+-------+
     test-bk | AppVM | fedora-44-xfce |     - |   red |
    
    qubesadmin.backup: -> Done.
```

</details>

<details><summary>Debian 13 (classic zlib) to and from Fedora 44 (zlib-ng)</summary>

```text
== 2026-12-15T14:53:20Z host <bare-metal-B> boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da ksm 0 xen 4.19.6
7282453137f9efbcbf5c9dcf92e8aa218637e5e45772c7d4935eb834a19d6024  /root/test/pkgs/libqubes-rpc-filecopy2_4.3.19+luw21_amd64.deb
5a934d09b3160673e8a97c31800e1677cc627bf06dd43f9105fa4e8e85bfa241  /root/test/pkgs/qubes-utils-libs-4.3.19-1.fc44.luw2both.x86_64.rpm
test-td: libqubes-rpc-filecopy2	4.3.19+deb13u1
test-td: qubes-core-agent	4.3.47-1+deb13u1
test-td: zlib1g:amd64	1:1.3.dfsg+really1.3.1-1+b1
test-td: Processing triggers for libc-bin (2.41-12+deb13u4) ...
test-td: libqubes-rpc-filecopy2	4.3.19+luw21
test-td: 36cca629c52d5e5839894bcc01ccb2dc85ea12083353b82f9f22f86b1f739b2c  /usr/lib/libqubes-rpc-filecopy.so.2
test-td: 	libqubes-pure.so.0 => /lib/libqubes-pure.so.0 (0x00007836338cb000)
test-td: 	libz.so.1 => /lib/x86_64-linux-gnu/libz.so.1 (0x00007836338ab000)
test-tf: qubes-utils-libs-4.3.19-1.fc44.x86_64
test-tf: zlib-ng-compat-2.3.3-3.fc44.x86_64
test-tf: zlib-ng-compat-2.3.3-3.fc44.i686
test-tf: qubes-utils-libs-4.3.19-1.fc44        ########################################
test-tf: qubes-utils-libs-4.3.19-1.fc44.luw2both.x86_64
test-tf: ffee268bb80ffb262cae131cba10c5d21c3baa8c679ef91d40917e0908ffc601  /usr/lib64/libqubes-rpc-filecopy.so.2
test-tf: 	libqubes-pure.so.0 => /lib64/libqubes-pure.so.0 (0x00007f879ad13000)
test-tf: 	libz.so.1 => /lib64/libz.so.1 (0x00007f879ace9000)
test-d1: template test-td
test-f1: template test-tf
test-fs: template fedora-44-xfce
== copies through the real qfile-agent and qubes.Filecopy service, joined in dom0 like dom0's qvm-copy-to-vm
d1->f1 64 MiB file: exit=0 sha256=match
d1->f1 tree: exit=0 digest=match symlink=f1
f1->d1 64 MiB file: exit=0 sha256=match
f1->d1 tree: exit=0 digest=match symlink=f1
d1->fs 64 MiB file: exit=0 sha256=match
d1->fs tree: exit=0 digest=match symlink=f1
fs->d1 64 MiB file: exit=0 sha256=match
fs->d1 tree: exit=0 digest=match symlink=f1
== CRC-32 alone in the patched Debian 13 qube (its zlib1g), CPU s/GiB, 1 GiB in 64 KiB pieces
zlib1g:amd64	1:1.3.dfsg+really1.3.1-1+b1
check value: main cbf43926 pr cbf43926 zlib cbf43926 (expect cbf43926)
zlib: 1.3.1
equivalence: 320114 checks, 0 mismatches
round 1: main 1.940 s/GiB (9217df02) pr156 0.699 s/GiB (9217df02) zlib 0.197 s/GiB (9217df02)
round 2: main 1.954 s/GiB (9217df02) pr156 0.718 s/GiB (9217df02) zlib 0.199 s/GiB (9217df02)
round 3: main 1.919 s/GiB (9217df02) pr156 0.694 s/GiB (9217df02) zlib 0.207 s/GiB (9217df02)
round 4: main 1.945 s/GiB (9217df02) pr156 0.694 s/GiB (9217df02) zlib 0.200 s/GiB (9217df02)
round 5: main 1.958 s/GiB (9217df02) pr156 0.734 s/GiB (9217df02) zlib 0.198 s/GiB (9217df02)
== done 2026-12-15T14:55:07Z
```

</details>

<details><summary>The checksum alone in a Fedora 44 qube</summary>

```text
== CRC-32 alone in the stock Fedora 44 qube (its zlib-ng-compat), CPU s/GiB, 1 GiB in 64 KiB pieces
zlib-ng-compat-2.3.3-3.fc44.x86_64
check value: main cbf43926 pr cbf43926 zlib cbf43926 (expect cbf43926)
zlib: 1.3.1.zlib-ng
equivalence: 320114 checks, 0 mismatches
round 1: main 1.897 s/GiB (9217df02) pr156 0.696 s/GiB (9217df02) zlib 0.019 s/GiB (9217df02)
round 2: main 1.896 s/GiB (9217df02) pr156 0.696 s/GiB (9217df02) zlib 0.019 s/GiB (9217df02)
round 3: main 1.884 s/GiB (9217df02) pr156 0.687 s/GiB (9217df02) zlib 0.019 s/GiB (9217df02)
round 4: main 1.873 s/GiB (9217df02) pr156 0.686 s/GiB (9217df02) zlib 0.018 s/GiB (9217df02)
round 5: main 1.872 s/GiB (9217df02) pr156 0.688 s/GiB (9217df02) zlib 0.018 s/GiB (9217df02)
```

</details>

<details><summary>Unit tests: make -C qrexec-lib check NO_REBUILD_TABLE=1 (branch, main checksum code, guard removed, CI flags, sanitizers, clang) and imgconverter</summary>

```text
== revision


== main-crc32.c-with-new-test


== revision-without-empty-call-guard
filecopy-test: filecopy-test.c:20: main: Assertion `Crc32_ComputeBuf(check, NULL, 0) == check' failed.
Aborted (core dumped)
make: *** [Makefile:27: check] Error 134

== revision-ci-coverage-flags
gcc --coverage -DCOVERAGE -I. -g -O2 -Wall -Wextra -Werror -pie -fPIC -Wmissing-declarations -Wmissing-prototypes -UNDEBUG -MD -MP -MF pack.o.dep -c -o pack.o pack.c
gcc -shared --coverage -Wl,--no-undefined,--as-needed,-Bsymbolic -L . -Wl,-soname,libqubes-rpc-filecopy.so.2 -o libqubes-rpc-filecopy.so.2 ioall.o copy-file.o crc32.o unpack.o pack.o libqubes-pure.so.0 -lz
gcc '-Wl,-rpath,$ORIGIN' --coverage -Wl,--no-undefined,--as-needed,-Bsymbolic -L . -o filecopy-test filecopy-test.o libqubes-rpc-filecopy.so.2 libqubes-pure.so.0
LD_LIBRARY_PATH=. ./validator-test
LD_LIBRARY_PATH=. ./filecopy-test
make: Leaving directory '<build-dir>/tmp/arms.tP67/ci/qrexec-lib'

== revision-gcc-asan-ubsan
gcc -fsanitize=address,undefined -fno-sanitize-recover=all -I. -g -O2 -Wall -Wextra -Werror -pie -fPIC -Wmissing-declarations -Wmissing-prototypes -UNDEBUG -MD -MP -MF pack.o.dep -c -o pack.o pack.c
gcc -shared -fsanitize=address,undefined -Wl,--no-undefined,--as-needed,-Bsymbolic -L . -Wl,-soname,libqubes-rpc-filecopy.so.2 -o libqubes-rpc-filecopy.so.2 ioall.o copy-file.o crc32.o unpack.o pack.o libqubes-pure.so.0 -lz
gcc '-Wl,-rpath,$ORIGIN' -fsanitize=address,undefined -Wl,--no-undefined,--as-needed,-Bsymbolic -L . -o filecopy-test filecopy-test.o libqubes-rpc-filecopy.so.2 libqubes-pure.so.0
LD_LIBRARY_PATH=. ./validator-test
LD_LIBRARY_PATH=. ./filecopy-test
make: Leaving directory '<build-dir>/tmp/arms.tP67/asan/qrexec-lib'

== revision-clang-werror
libs=$(pkg-config --libs icu-uc) && gcc '-Wl,-rpath,$ORIGIN' -Wl,--no-undefined,--as-needed,-Bsymbolic -L . -o validator-test validator-test.o libqubes-pure.so.0 $libs
gcc -I. -g -O2 -Wall -Wextra -Werror -pie -fPIC -Wmissing-declarations -Wmissing-prototypes -UNDEBUG -MD -MP -MF filecopy-test.o.dep -c -o filecopy-test.o filecopy-test.c
gcc '-Wl,-rpath,$ORIGIN' -Wl,--no-undefined,--as-needed,-Bsymbolic -L . -o filecopy-test filecopy-test.o libqubes-rpc-filecopy.so.2 libqubes-pure.so.0
LD_LIBRARY_PATH=. ./validator-test
LD_LIBRARY_PATH=. ./filecopy-test
make: Leaving directory '<build-dir>/tmp/arms.tP67/clang/qrexec-lib'

== imgconverter-tests
test_23_get_from_stream_header_too_long (qubesimgconverter.test.TestCaseImage.test_23_get_from_stream_header_too_long) ... ok

----------------------------------------------------------------------
Ran 14 tests in 0.014s

OK
```

</details>
