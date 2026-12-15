<details><summary>Build: how the tested packages were made</summary>

```
# python3-qubesadmin / qubes-core-admin-client built the way they ship (rpmbuild of the repo spec, Fedora 41
# container); rebuilding v4.3.36 this way gives the same file digests as the signed 4.3.36 (except .pyc/docs).
before: signed python3-qubesadmin-4.3.36-1.fc41 + qubes-core-admin-client-4.3.36-1.fc41 (as installed)
after:  bp543 = v4.3.36 + cherry-pick of PR head 8df821b6cb0ebf9f9be50eca0ad51c50d522e22e (clean) -> 0f210489641ee4cb5893b1a13ef0c18a745e8fb7
  python3-qubesadmin-4.3.36-1.l1bp543.fc41.noarch.rpm       sha256 9f74fef172e88e0d21058a00f110d9e3e5d75451dae20dad38ba97d67f535dae
  qubes-core-admin-client-4.3.36-1.l1bp543.fc41.noarch.rpm  sha256 894ca4e49732548f94d40f24b7429e7bf4b8a87af5ca62c0b8b018078bfa9c34
# restore DisposableVM: management_dispvm set to e2e-l1-mgmtdvm for the run only (template e2e-l1-tpl = clone of
# fedora-44-xfce + signed qubes-core-admin-client-4.3.36-1.fc44, scrypt-1.3.3-1.fc44, qubes-rpm-oxide-0.2.9-1.fc44)
```

</details>

<details><summary>Setup: versions and stock file hashes</summary>

```
[14:25:12] === core-admin-client#543 run; lock held by pid 1274316
[14:25:12] boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da; KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

<details><summary>Before run: stock</summary>

```
[14:25:12] ##### ARM before: pkgs/stock
[14:25:12] installing: python3-qubesadmin-4.3.36-1.fc41.noarch.rpm qubes-core-admin-client-4.3.36-1.fc41.noarch.rpm 
qubes-core-admin-client-4.3.36-1.fc41 ########################################
python3-qubesadmin-4.3.36-1.fc41      ########################################
[14:25:13] now: python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch 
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
[14:25:13] [before] management_dispvm: '' -> 'e2e-l1-mgmtdvm' (template e2e-l1-tpl)
[14:25:13] [before] qvm-backup-restore --paranoid-mode --auto-close -d e2e-l1-store /home/user/bk/qubes-backup-2026-12-12T094930
       name |  type |       template | netvm | label |
------------+-------+----------------+-------+-------+
 e2e-l1-bk3 | AppVM | fedora-44-xfce |     - |   red |
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
exit code: 0
[14:25:40] [before] exit=0
[14:25:40] [before] tags of restored e2e-l1-bk3: audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-12 
[14:25:40] [before] qubes with tag backup-restore-mgmt: e2e-l1-bk3 
[14:25:48] [before] from restored e2e-l1-bk3: qrexec-client-vm dom0 admin.vm.List => 0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
debian-13-xfce class=TemplateVM state=Halted uuid=210c636a-66f5-42b6-a41e-29c16fe65 [rc=0]
[14:25:56] [before] management_dispvm restored: ''
[14:25:56] [before] leftover restore tags: e2e-l1-store 
[14:25:56] [before] removed the leftover backup-restore-storage tag from e2e-l1-store so the next run starts clean
[14:25:56] ##### ARM before done
```

</details>

<details><summary>After run: l1bp543</summary>

```
[14:25:56] ##### ARM after: pkgs/rpms/l1bp543
[14:25:56] installing: python3-qubesadmin-4.3.36-1.l1bp543.fc41.noarch.rpm qubes-core-admin-client-4.3.36-1.l1bp543.fc41.noarch.rpm 
qubes-core-admin-client-4.3.36-1.fc41 ########################################
python3-qubesadmin-4.3.36-1.fc41      ########################################
[14:25:57] now: python3-qubesadmin-4.3.36-1.l1bp543.fc41.noarch qubes-core-admin-client-4.3.36-1.l1bp543.fc41.noarch 
b461cd25234b057f6f8f751bb3693b7a9807e32d09ad0c8d7b422b378bfa14e6 /usr/lib/python3.13/site-packages/qubesadmin/app.py
269a376779a1ea5544102968a21cd6a1b6b15bef0fd78976d1b927dbb402b40b /usr/lib/python3.13/site-packages/qubesadmin/backup/__init__.py
f5ad6d0f8a0b9bd84a57aa9c809d121778f186b9d6f0d27b7ab5ca4a67e101e8 /usr/lib/python3.13/site-packages/qubesadmin/backup/core3.py
ade9d02359d59a8f7ea6dc261e6f5b358f65dc1614e8d540ae80557f5f24fab8 /usr/lib/python3.13/site-packages/qubesadmin/backup/dispvm.py
def0772a5f20b98eab6703fd5feb4bfd53195d22be404edeed21490ada3f2956 /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
d951890bf826f79d6bf809cca8fc7f22d768751cc163ed13e0359b0f59946192 /usr/lib/python3.13/site-packages/qubesadmin/tests/backup/__init__.py
f74b4a7fb5be55f99013eb528534aff36a20060bddd130c3ee0694116d539fe6 /usr/lib/python3.13/site-packages/qubesadmin/tests/backup/dispvm.py
cd3f69b90a576420d070894c3566371fcc5170f7676316c29b357f7cf976112f /usr/lib/python3.13/site-packages/qubesadmin/tests/tools/qvm_template.py
97e3a258c812e599d4c0b974d4afadfd9ddff82e8af508f3068f12b60379cc6e /usr/lib/python3.13/site-packages/qubesadmin/tests/tools/qvm_template_postprocess.py
86c489a75832f5165cf0a92f4dac693a05f5c31d5430b6828ed9290d333a19fb /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template.py
74b1e2d5eb89768e8a5926ac9a88da28bf34adcb8d3abff311770da8c39981f8 /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template_postprocess.py
[14:25:57] [after] management_dispvm: '' -> 'e2e-l1-mgmtdvm' (template e2e-l1-tpl)
[14:25:57] [after] qvm-backup-restore --paranoid-mode --auto-close -d e2e-l1-store /home/user/bk/qubes-backup-2026-12-12T094930
       name |  type |       template | netvm | label |
------------+-------+----------------+-------+-------+
 e2e-l1-bk3 | AppVM | fedora-44-xfce |     - |   red |
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
exit code: 0
[14:26:24] [after] exit=0
[14:26:24] [after] tags of restored e2e-l1-bk3: audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-12 
[14:26:25] [after] qubes with tag backup-restore-mgmt: 
[14:26:32] [after] from restored e2e-l1-bk3: qrexec-client-vm dom0 admin.vm.List => Request refused
 [rc=0]
[14:26:40] [after] management_dispvm restored: ''
[14:26:40] [after] leftover restore tags: e2e-l1-store 
[14:26:40] [after] removed the leftover backup-restore-storage tag from e2e-l1-store so the next run starts clean
[14:26:40] ##### ARM after done
```

</details>

<details><summary>Restore of the stock packages and final check</summary>

```
[14:26:40] --- restore (trap)
python3-qubesadmin-4.3.36-1.l1bp543.fc########################################
[14:26:41] rpm -V python3-qubesadmin qubes-core-admin-client: clean
[14:26:41] boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da; KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

