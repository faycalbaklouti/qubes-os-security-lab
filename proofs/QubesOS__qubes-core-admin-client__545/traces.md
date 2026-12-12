<details><summary>Build: how the tested packages were made</summary>

```
# python3-qubesadmin / qubes-core-admin-client built the way they ship: rpmbuild of
# rpm_spec/qubes-core-admin-client.spec.in in a Fedora 41 container. Check of the method: rebuilding tag v4.3.36
# gives the same file digests as the signed 4.3.36 packages (except .pyc/docs).
# The PR targets main (4.4.3), which needs qubes-core-dom0 >= 4.4.1 and qubes-core-qrexec >= 4.4.2, so the PR was
# ported to release4.3 (v4.3.36): five hunks did not apply because main has extra context (max_size accounting,
# extract_error); the PR's own changed lines were applied by hand. A sorted diff of the changed lines against the
# PR differs only in that main-only context (vms_max_size, one reformatted list comprehension).
before: signed python3-qubesadmin-4.3.36-1.fc41 + qubes-core-admin-client-4.3.36-1.fc41 (as installed)
after:  bp545 = v4.3.36 + port of PR head c2630eefbd87e9b6d7570447b4bb218dd5d7ca7c -> 47d19be759f3432ae67b4fb9fdfafa5ce98d410a
  python3-qubesadmin-4.3.36-1.l1bp545.fc41.noarch.rpm       sha256 a8adbf0921c965be6eda6fa1c2961ad2243c6131859791dc6291f94662d59dfc
  qubes-core-admin-client-4.3.36-1.l1bp545.fc41.noarch.rpm  sha256 51896caf88e6943a34055c92df56eb5d08395daefe65f5310a644e54d3255ca5
# each arm: rpm -Uvh --oldpackage --replacepkgs <both rpms>; restore: the signed 4.3.36 rpms, rpm -V clean
# test backups: one honest qvm-backup of e2e-l1-bk5 (5 MiB random marker, one firewall rule), and copies made by
# craft545.py (in raw/): private.img removed; backup-header.hmac scrypt header set to N=2^14 r=8 p=2^14 (checksum
# fixed); firewall.xml.000 re-encrypted with the real passphrase around data that is not a tar; qubes.xml.000
# re-encrypted with a 40 MiB qubes.xml (valid XML plus a long comment); a repacked honest copy as control.
```

</details>

<details><summary>Setup: versions and stock file hashes</summary>

```
[12:17:51] === core-admin-client#545 run; lock held by pid 1034547
[12:17:51] KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

<details><summary>Before run: stock</summary>

```
[12:17:51] ##### ARM before: pkgs/stock
[12:17:51] installing: python3-qubesadmin-4.3.36-1.fc41.noarch.rpm qubes-core-admin-client-4.3.36-1.fc41.noarch.rpm 
qubes-core-admin-client-4.3.36-1.fc41 ########################################
python3-qubesadmin-4.3.36-1.fc41      ########################################
[12:17:52] now: python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch 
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
[12:18:00] [before] verify-only qubes-2026-12-12T094758: exit=0 after 8.1s; scrypt processes still running at the end: 0
      qubesadmin.backup: -> Verifying e2e-l1-bk5...
      qubesadmin.backup: Extracting data: 105.3 MiB to restore
      The following VMs are included in the backup:
      qubesadmin.backup: -> Done.
[12:18:09] [before] verify-only repacked-honest.bk: exit=0 after 8.4s; scrypt processes still running at the end: 0
      qubesadmin.backup: -> Verifying e2e-l1-bk5...
      qubesadmin.backup: Extracting data: 105.3 MiB to restore
      The following VMs are included in the backup:
      qubesadmin.backup: -> Done.
[12:18:14] [before] verify-only missing-private.bk: exit=0 after 5.5s; scrypt processes still running at the end: 0
      qubesadmin.backup: -> Verifying e2e-l1-bk5...
      qubesadmin.backup: Extracting data: 105.3 MiB to restore
      The following VMs are included in the backup:
      qubesadmin.backup: -> Done.
[12:18:20] [before] verify-only tar-error.bk: exit=0 after 6.0s; scrypt processes still running at the end: 0
      qubesadmin.backup: -> Verifying e2e-l1-bk5...
      qubesadmin.backup: Extracting data: 105.3 MiB to restore
      The following VMs are included in the backup:
      qubesadmin.backup: -> Done.
[12:18:22] [before] verify-only big-xml.bk: exit=1 after 1.8s; scrypt processes still running at the end: 0
        File "src/lxml/parser.pxi", line 743, in lxml.etree._handleParseResult
        File "src/lxml/parser.pxi", line 672, in lxml.etree._raiseParseError
        File "/root/QubesIncoming/backup#restore/tmpvfku089w/qubes-restored.xml", line 1843
      lxml.etree.XMLSyntaxError: Comment too big found, line 1843, column 10003067
[12:19:23] [before] verify-only scrypt-work.bk: exit=124 (killed by timeout 60s) after 60.0s; scrypt processes still running at the end: 0
      app: Checking backup content...
[12:19:23] [before] regression: full restore of the honest backup (--rename-conflicting)
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
[12:19:43] [before] restore exit=0
usage: qvm-start [--verbose] [--quiet] [--help] [--version] [--all]
                 [--exclude EXCLUDE] [--skip-if-running] [--drive DRIVE |
                 --hddisk IMAGE | --cdrom IMAGE | --install-windows-tools]
                 [VMNAME ...]
qvm-start: error: one of the arguments --all VMNAME is required
[12:19:43] [before] firewall of : 
usage: qvm-shutdown [--verbose] [--quiet] [--help] [--version] [--all]
                    [--exclude EXCLUDE] [--wait] [--timeout TIMEOUT] [--force]
                    [--dry-run]
                    [VMNAME ...]
qvm-shutdown: error: one of the arguments --all VMNAME is required
usage: qvm-remove [--verbose] [--quiet] [--help] [--version] [--all]
                  [--exclude EXCLUDE] [--force]
                  [VMNAME ...]
qvm-remove: error: one of the arguments --all VMNAME is required
[12:19:43] [before] removed 
[12:19:43] ##### ARM before done
```

</details>

<details><summary>After run: l1bp545</summary>

```
[12:19:43] ##### ARM after: pkgs/rpms/l1bp545
[12:19:43] installing: python3-qubesadmin-4.3.36-1.l1bp545.fc41.noarch.rpm qubes-core-admin-client-4.3.36-1.l1bp545.fc41.noarch.rpm 
qubes-core-admin-client-4.3.36-1.fc41 ########################################
python3-qubesadmin-4.3.36-1.fc41      ########################################
[12:19:44] now: python3-qubesadmin-4.3.36-1.l1bp545.fc41.noarch qubes-core-admin-client-4.3.36-1.l1bp545.fc41.noarch 
b461cd25234b057f6f8f751bb3693b7a9807e32d09ad0c8d7b422b378bfa14e6 /usr/lib/python3.13/site-packages/qubesadmin/app.py
22c61231826787c084e594acc08efe6df0ae47d32edd9eb2d83b9d55ff9b419d /usr/lib/python3.13/site-packages/qubesadmin/backup/__init__.py
1a9ac88dfe6b2a422e7875a0dd9b932a5e0c362b166f18604c5a336a13538041 /usr/lib/python3.13/site-packages/qubesadmin/backup/core3.py
7bc7a9e8dfa9ff38da4fa0f5f91801bdc8f87d86b4125bf9c956e17f3e9670b4 /usr/lib/python3.13/site-packages/qubesadmin/backup/dispvm.py
3ecaf217606f3e298d133f91aea4a4502443ba80cba0917c295a1eddfbadfa2b /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
d951890bf826f79d6bf809cca8fc7f22d768751cc163ed13e0359b0f59946192 /usr/lib/python3.13/site-packages/qubesadmin/tests/backup/__init__.py
0d62924219d6159437ce294249bb05a9bf14e3b80cb1990cf7a76482ed882b3c /usr/lib/python3.13/site-packages/qubesadmin/tests/backup/dispvm.py
cd3f69b90a576420d070894c3566371fcc5170f7676316c29b357f7cf976112f /usr/lib/python3.13/site-packages/qubesadmin/tests/tools/qvm_template.py
97e3a258c812e599d4c0b974d4afadfd9ddff82e8af508f3068f12b60379cc6e /usr/lib/python3.13/site-packages/qubesadmin/tests/tools/qvm_template_postprocess.py
86c489a75832f5165cf0a92f4dac693a05f5c31d5430b6828ed9290d333a19fb /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template.py
74b1e2d5eb89768e8a5926ac9a88da28bf34adcb8d3abff311770da8c39981f8 /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template_postprocess.py
[12:19:52] [after] verify-only qubes-2026-12-12T094758: exit=0 after 7.8s; scrypt processes still running at the end: 0
      qubesadmin.backup: -> Verifying e2e-l1-bk5...
      qubesadmin.backup: Extracting data: 105.3 MiB to restore
      The following VMs are included in the backup:
      qubesadmin.backup: -> Done.
[12:20:00] [after] verify-only repacked-honest.bk: exit=0 after 8.0s; scrypt processes still running at the end: 0
      qubesadmin.backup: -> Verifying e2e-l1-bk5...
      qubesadmin.backup: Extracting data: 105.3 MiB to restore
      The following VMs are included in the backup:
      qubesadmin.backup: -> Done.
[12:20:06] [after] verify-only missing-private.bk: exit=1 after 5.6s; scrypt processes still running at the end: 0
      qubesadmin.backup: -> Verifying e2e-l1-bk5...
      qubesadmin.backup: Extracting data: 105.3 MiB to restore
      The following VMs are included in the backup:
      qvm-backup-restore: error: Backup is missing expected files: vm37/private.img
[12:20:12] [after] verify-only tar-error.bk: exit=1 after 5.8s; scrypt processes still running at the end: 0
          raise QubesException('Failed to extract: {}'.format(', '.join(
              str(f) for f in dict.fromkeys(self.failed_files))))
      qubesadmin.exc.QubesException: Failed to extract: /root/QubesIncoming/backup#restore/tmpdelglv41/vm37/firewall.xml.000
      qvm-backup-restore: error: unable to extract the qubes backup. Check extracting process errors.
[12:20:14] [after] verify-only big-xml.bk: exit=1 after 1.6s; scrypt processes still running at the end: 0
          raise QubesException('Failed to extract: {}'.format(', '.join(
              str(f) for f in dict.fromkeys(self.failed_files))))
      qubesadmin.exc.QubesException: Failed to extract: qubes.xml.000
      qvm-backup-restore: error: unable to extract the qubes backup. Check extracting process errors.
[12:20:14] [after] verify-only scrypt-work.bk: exit=1 after 0.4s; scrypt processes still running at the end: 0
      app: Checking backup content...
      qvm-backup-restore: error: Corrupted backup header (hmac verification failed). Is the password correct?
[12:20:14] [after] regression: full restore of the honest backup (--rename-conflicting)
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
[12:20:34] [after] restore exit=0
usage: qvm-start [--verbose] [--quiet] [--help] [--version] [--all]
                 [--exclude EXCLUDE] [--skip-if-running] [--drive DRIVE |
                 --hddisk IMAGE | --cdrom IMAGE | --install-windows-tools]
                 [VMNAME ...]
qvm-start: error: one of the arguments --all VMNAME is required
[12:20:35] [after] firewall of : 
usage: qvm-shutdown [--verbose] [--quiet] [--help] [--version] [--all]
                    [--exclude EXCLUDE] [--wait] [--timeout TIMEOUT] [--force]
                    [--dry-run]
                    [VMNAME ...]
qvm-shutdown: error: one of the arguments --all VMNAME is required
usage: qvm-remove [--verbose] [--quiet] [--help] [--version] [--all]
                  [--exclude EXCLUDE] [--force]
                  [VMNAME ...]
qvm-remove: error: one of the arguments --all VMNAME is required
[12:20:35] [after] removed 
[12:20:35] ##### ARM after done
```

</details>

<details><summary>Restore of the stock packages and final check</summary>

```
[12:20:35] --- restore (trap)
python3-qubesadmin-4.3.36-1.l1bp545.fc########################################
[12:20:36] rpm -V python3-qubesadmin qubes-core-admin-client: clean
[12:20:36] KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

<details><summary>Regression check after the run: the restored qubes (stock arm -1, PR arm -2) have the original marker and firewall rule</summary>

```
$ for q in e2e-l1-bk5-1 e2e-l1-bk5-2; do qvm-start -q $q; qvm-run -p $q 'sha256sum /home/user/marker'; qvm-shutdown --wait $q; done
e2e-l1-bk5-1 880ee0ab1a6a70a0c14d3e7e50cc2447ec5fd67b4e0146fda546da9a4300be6c  /home/user/marker
e2e-l1-bk5-2 880ee0ab1a6a70a0c14d3e7e50cc2447ec5fd67b4e0146fda546da9a4300be6c  /home/user/marker
(original e2e-l1-bk5: 880ee0ab1a6a70a0c14d3e7e50cc2447ec5fd67b4e0146fda546da9a4300be6c, printed when the marker was written)
$ qvm-firewall e2e-l1-bk5-2 list
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -             -         -        -               -          -       -
1   accept  192.0.2.1/32  -         -        -               -          -       -
```

</details>

