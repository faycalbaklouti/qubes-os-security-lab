<details><summary>Build: how the tested packages were made</summary>

```
# python3-qubesadmin / qubes-core-admin-client built the way they ship (rpmbuild of the repo spec, Fedora 41
# container); rebuilding v4.3.36 this way gives the same file digests as the signed 4.3.36 (except .pyc/docs).
before: signed python3-qubesadmin-4.3.36-1.fc41 + qubes-core-admin-client-4.3.36-1.fc41 (as installed)
after:  bp540 = v4.3.36 + PR head acd747bd6d81476fd20a16b6a8fea409363ffb0e (tool and test hunks apply; the spec hunk
        "Requires: rpm >= 4.17" added by hand next to the same line) -> ba70ee83a0ff5cd73b2bca112264398c2b33d140;
        changed lines identical to the PR's
  python3-qubesadmin-4.3.36-1.l1bp540.fc41.noarch.rpm       sha256 674da67c393b42c93ab26dc81be25e4e70181d63388e60620e644f950303762c
  qubes-core-admin-client-4.3.36-1.l1bp540.fc41.noarch.rpm  sha256 8dad8ed8d22f30136c9292373160e06981b5337b56a7ab9c657f3c8266978204
template package: qubes-template-debian-13-minimal-4.3.0-202607181310.noarch.rpm from yum.qubes-os.org r4.3 templates-itl
        sha256 9a43582a68aca5076de62caa229e8d82dd0958210053e1734d383c99462a4bd9 (rpm -K in dom0: digests signatures OK)
```

</details>

<details><summary>Setup: versions and stock file hashes</summary>

```
[14:50:32] === core-admin-client#540 run; lock held by pid 1325262
[14:50:32] boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da; KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

<details><summary>Before run: stock</summary>

```
[14:50:32] ##### ARM before: pkgs/stock
[14:50:32] installing: python3-qubesadmin-4.3.36-1.fc41.noarch.rpm qubes-core-admin-client-4.3.36-1.fc41.noarch.rpm 
qubes-core-admin-client-4.3.36-1.fc41 ########################################
python3-qubesadmin-4.3.36-1.fc41      ########################################
[14:50:33] now: python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch 
b461cd25234b057f6f8f751bb3693b7a9807e32d09ad0c8d7b422b378bfa14e6 /usr/lib/python3.13/site-packages/qubesadmin/app.py
269a376779a1ea5544102968a21cd6a1b6b15bef0fd78976d1b927dbb402b40b /usr/lib/python3.13/site-packages/qubesadmin/backup/__init__.py
f5ad6d0f8a0b9bd84a57aa9c809d121778f186b9d6f0d27b7ab5ca4a67e101e8 /usr/lib/python3.13/site-packages/qubesadmin/backup/core3.py
3c98aeab746d9eb1771c1b2129b225e650d95f832e88d4c6750d2b0f165d42e8 /usr/lib/python3.13/site-packages/qubesadmin/backup/dispvm.py
def0772a5f20b98eab6703fd5feb4bfd53195d22be404edeed21490ada3f2956 /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
d951890bf826f79d6bf809cca8fc7f22d768751cc163ed13e0359b0f59946192 /usr/lib/python3.13/site-packages/qubesadmin/tests/backup/__init__.py
0d62924219d6159437ce294249bb05a9bf14e3b80cb1990cf7a76482ed882b3c /usr/lib/python3.13/site-packages/qubesadmin/tests/backup/dispvm.py
cd3f69b90a576420d070894c3566371fcc5170f7676316c29b357f7cf976112f /usr/lib/python3.13/site-packages/qubesadmin/tests/tools/qvm_template.py
97e3a258c812e599d4c0b974d4afadfd9ddff82e8af508f3068f12b60379cc6e /usr/lib/python3.13/site-packages/qubesadmin/tests/tools/qvm_template_postprocess.py
86c489a75832f5165cf0a92f4dac693a05f5c31d5430b6828ed9290d333a19fb /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template.py
74b1e2d5eb89768e8a5926ac9a88da28bf34adcb8d3abff311770da8c39981f8 /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template_postprocess.py
[14:50:33] [before] qvm-template install --skip-start qubes-template-debian-13-minimal-4.3.0-202607181310.noarch.rpm (local file, signature checked by qvm-template; --skip-start so the root volume is hashed before the template first boots)
         ~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
PermissionError: [Errno 13] Permission denied: '/var/tmp/tmpr6x2yma2/var/lib/qubes/vm-templates/debian-13-minimal/vm-whitelisted-appmenus.list'
debian-13-minimal: Failed to set default application list: Command '['runuser', '-u', 'user', '--', 'env', 'DISPLAY=:0', 'qvm-appmenus', '--set-default-whitelist=/var/tmp/tmpr6x2yma2/var/lib/qubes/vm-templates/debian-13-minimal/vm-whitelisted-appmenus.list', 'debian-13-minimal']' returned non-zero exit status 1.
[14:52:15] [before] exit=0; 101.66 s wall, 99.36 s user + 92.37 s sys (qvm-template and its children)
[14:52:15] [before] rpm2archive and tar command lines seen while installing (ps every 0.2 s):
      rpm2archive -
      tar xSOf -
      tar xz -C /var/tmp/tmpr6x2yma2 ./var/lib/qubes/vm-templates/debian-13-minimal/ --exclude=root.img.part.?[!0] --exclude=root.img.part.[!0]0
      tar xzSOf - --wildcards */root.img.part.*
[14:52:35] [before] root volume sha256: 3bd59fca54f29a282340e5e8e24642291f14822aada2c8ac500c29f17a03c4b4
[14:52:37] [before] template boots: 2026-12-12 14:52:37.168 qrexec-client[1329575]: qrexec-daemon-common.c:268:connect_unix_socket: connect /var/run/qubes/qrexec.debian-13-minimal: No such file or directory
qvm-shutdown: error: Failed to shut down: debian-13-minimal
[14:53:37] [before] qvm-template list --installed: debian-13-minimal 0:4.3.0-202607181310 @commandline
Are you sure? [y/N] qvm-template: error: Domain is not powered off: 'debian-13-minimal'
[14:53:37] [before] qvm-template remove exit=0; exists now: qvm-check: debian-13-minimal: exists
[14:53:37] ##### ARM before done
```

</details>

<details><summary>After run: l1bp540</summary>

```
[14:53:37] ##### ARM after: pkgs/rpms/l1bp540
[14:53:37] installing: python3-qubesadmin-4.3.36-1.l1bp540.fc41.noarch.rpm qubes-core-admin-client-4.3.36-1.l1bp540.fc41.noarch.rpm 
qubes-core-admin-client-4.3.36-1.fc41 ########################################
python3-qubesadmin-4.3.36-1.fc41      ########################################
[14:53:38] now: python3-qubesadmin-4.3.36-1.l1bp540.fc41.noarch qubes-core-admin-client-4.3.36-1.l1bp540.fc41.noarch 
b461cd25234b057f6f8f751bb3693b7a9807e32d09ad0c8d7b422b378bfa14e6 /usr/lib/python3.13/site-packages/qubesadmin/app.py
269a376779a1ea5544102968a21cd6a1b6b15bef0fd78976d1b927dbb402b40b /usr/lib/python3.13/site-packages/qubesadmin/backup/__init__.py
f5ad6d0f8a0b9bd84a57aa9c809d121778f186b9d6f0d27b7ab5ca4a67e101e8 /usr/lib/python3.13/site-packages/qubesadmin/backup/core3.py
3c98aeab746d9eb1771c1b2129b225e650d95f832e88d4c6750d2b0f165d42e8 /usr/lib/python3.13/site-packages/qubesadmin/backup/dispvm.py
def0772a5f20b98eab6703fd5feb4bfd53195d22be404edeed21490ada3f2956 /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
d951890bf826f79d6bf809cca8fc7f22d768751cc163ed13e0359b0f59946192 /usr/lib/python3.13/site-packages/qubesadmin/tests/backup/__init__.py
0d62924219d6159437ce294249bb05a9bf14e3b80cb1990cf7a76482ed882b3c /usr/lib/python3.13/site-packages/qubesadmin/tests/backup/dispvm.py
1450fcd5b267b8ecad38f5e39b7b9c5b32aa2f8c1087a99ab90a4cea1387cdc7 /usr/lib/python3.13/site-packages/qubesadmin/tests/tools/qvm_template.py
fad69075d4bd495e860c51af864ddfc4d64dc083b16960288ac665c2f56a8a12 /usr/lib/python3.13/site-packages/qubesadmin/tests/tools/qvm_template_postprocess.py
61b78d228756bd810670ffaa320c363997f889e70388a9483f032feffbfb08f5 /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template.py
a2ff8b362f8729116160d34ceb63b252655c47afe78040a72895b69cdc8f32db /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template_postprocess.py
[14:53:46] [after] qvm-template install --skip-start qubes-template-debian-13-minimal-4.3.0-202607181310.noarch.rpm (local file, signature checked by qvm-template; --skip-start so the root volume is hashed before the template first boots)
         ~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
PermissionError: [Errno 13] Permission denied: '/var/tmp/tmp31rk0xdn/var/lib/qubes/vm-templates/debian-13-minimal/vm-whitelisted-appmenus.list'
debian-13-minimal: Failed to set default application list: Command '['runuser', '-u', 'user', '--', 'env', 'DISPLAY=:0', 'qvm-appmenus', '--set-default-whitelist=/var/tmp/tmp31rk0xdn/var/lib/qubes/vm-templates/debian-13-minimal/vm-whitelisted-appmenus.list', 'debian-13-minimal']' returned non-zero exit status 1.
[14:55:12] [after] exit=0; 85.68 s wall, 66.17 s user + 90.36 s sys (qvm-template and its children)
[14:55:12] [after] rpm2archive and tar command lines seen while installing (ps every 0.2 s):
      rpm2archive -n -
      tar x -C /var/tmp/tmp31rk0xdn ./var/lib/qubes/vm-templates/debian-13-minimal/ --exclude=root.img.part.?[!0] --exclude=root.img.part.[!0]0
      tar xSOf -
      tar xSOf - --wildcards */root.img.part.*
[14:55:33] [after] root volume sha256: 3bd59fca54f29a282340e5e8e24642291f14822aada2c8ac500c29f17a03c4b4
[14:55:36] [after] template boots: 2026-12-12 14:55:36.107 qrexec-client[1337880]: qrexec-daemon-common.c:268:connect_unix_socket: connect /var/run/qubes/qrexec.debian-13-minimal: No such file or directory
qvm-shutdown: error: Failed to shut down: debian-13-minimal
[14:56:36] [after] qvm-template list --installed: debian-13-minimal 0:4.3.0-202607181310 @commandline
Are you sure? [y/N] qvm-template: error: Domain is not powered off: 'debian-13-minimal'
[14:56:36] [after] qvm-template remove exit=0; exists now: qvm-check: debian-13-minimal: exists
[14:56:36] ##### ARM after done
```

</details>

<details><summary>Restore of the stock packages and final check</summary>

```
[14:56:36] --- restore (trap)
python3-qubesadmin-4.3.36-1.l1bp540.fc########################################
[14:56:37] rpm -V python3-qubesadmin qubes-core-admin-client: clean
[14:56:37] boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da; KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

