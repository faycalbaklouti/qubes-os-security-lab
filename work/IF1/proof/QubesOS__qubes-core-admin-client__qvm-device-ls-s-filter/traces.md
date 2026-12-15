<details><summary>Before: 4.3.36-1.fc41 (stock), setup and the listing commands</summary>

```
### host=dom0 boot_id=9bccaff0-3a90-4cdf-9acb-54751700579b date=2026-12-12T23:50:42Z (nested Qubes OS 4.3.2 lab, KSM on at L0)
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
+ qvm-check -q e2e-if1-pci
+ qvm-create --class AppVM --template fedora-44-xfce --label red e2e-if1-pci
+ qvm-prefs e2e-if1-pci virt_mode hvm
+ qvm-pci assign --required e2e-if1-pci dom0:00_1f.3
+ qvm-check -q e2e-if1-blk
+ qvm-create --class AppVM --template fedora-44-xfce --label red e2e-if1-blk
+ '[' -f /root/completion-20261212/IF1/blk.img ']'
+ truncate -s 16M /root/completion-20261212/IF1/blk.img
+ losetup -j /root/completion-20261212/IF1/blk.img
+ grep -q .
+ losetup -f --show /root/completion-20261212/IF1/blk.img
/dev/loop6
++ losetup -j /root/completion-20261212/IF1/blk.img
++ cut -d: -f1
++ head -1
+ loop=/dev/loop6
+ loop=loop6
++ seq 30
+ for i in $(seq 30)
+ qvm-block ls dom0
+ grep -q dom0:loop6
+ break
+ qvm-block ls dom0
dom0:loop6  Block_Storage: hosted by dom0 /root/completion-20261212/IF1/blk.img  
+ qvm-block ls -s e2e-if1-blk
+ grep -q '\*'
+ qvm-block assign e2e-if1-blk dom0:loop6
+ set +x
dom0:00_1f.3  0x8086:0x2930::p0c0500  *e2e-if1-pci (required)
dom0:loop6  :6  *e2e-if1-blk (auto-attach)

### host=dom0 boot_id=9bccaff0-3a90-4cdf-9acb-54751700579b date=2026-12-12T23:50:49Z (nested Qubes OS 4.3.2 lab, KSM on at L0)
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
$ qvm-pci ls -s work
dom0:00_1f.3  0x8086:0x2930::p0c0500  *e2e-if1-pci (required)
[exit status 0]
$ qvm-pci ls -s sys-net
dom0:00_1f.3  0x8086:0x2930::p0c0500  *e2e-if1-pci (required)
[exit status 0]
$ qvm-pci ls -s e2e-if1-pci
dom0:00_1f.3  0x8086:0x2930::p0c0500  *e2e-if1-pci (required)
[exit status 0]
$ qvm-pci ls -s dom0
dom0:00_00.0  PCI_Bridge: Intel Corporation 82G33/G31/P35/P31 Express DRAM Controller
dom0:00_01.0  Display: unknown vendor unknown pci device
dom0:00_02.0  Storage: Red Hat, Inc. Virtio SCSI
dom0:00_03.0  Network: Intel Corporation 82574L Gigabit Network Connection
dom0:00_04.0  Communication controller: Red Hat, Inc. Virtio console
dom0:00_1f.0  PCI_Bridge: Intel Corporation 82801IB (ICH9) LPC Interface Controller
dom0:00_1f.2  Storage: Intel Corporation 82801IR/IO/IH (ICH9R/DO/DH) 6 port SATA Controller [AHCI mode]
dom0:00_1f.3  0x8086:0x2930::p0c0500                                                                     *e2e-if1-pci (required)
dom0:00_1f.3  PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller
[exit status 0]
$ qvm-pci ls -s
dom0:00_00.0  PCI_Bridge: Intel Corporation 82G33/G31/P35/P31 Express DRAM Controller
dom0:00_01.0  Display: unknown vendor unknown pci device
dom0:00_02.0  Storage: Red Hat, Inc. Virtio SCSI
dom0:00_03.0  Network: Intel Corporation 82574L Gigabit Network Connection
dom0:00_04.0  Communication controller: Red Hat, Inc. Virtio console
dom0:00_1f.0  PCI_Bridge: Intel Corporation 82801IB (ICH9) LPC Interface Controller
dom0:00_1f.2  Storage: Intel Corporation 82801IR/IO/IH (ICH9R/DO/DH) 6 port SATA Controller [AHCI mode]
dom0:00_1f.3  0x8086:0x2930::p0c0500                                                                     *e2e-if1-pci (required)
dom0:00_1f.3  PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller
[exit status 0]
$ qvm-pci ls
dom0:00_00.0  PCI_Bridge: Intel Corporation 82G33/G31/P35/P31 Express DRAM Controller
dom0:00_01.0  Display: unknown vendor unknown pci device
dom0:00_02.0  Storage: Red Hat, Inc. Virtio SCSI
dom0:00_03.0  Network: Intel Corporation 82574L Gigabit Network Connection
dom0:00_04.0  Communication controller: Red Hat, Inc. Virtio console
dom0:00_1f.0  PCI_Bridge: Intel Corporation 82801IB (ICH9) LPC Interface Controller
dom0:00_1f.2  Storage: Intel Corporation 82801IR/IO/IH (ICH9R/DO/DH) 6 port SATA Controller [AHCI mode]
dom0:00_1f.3  PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller
[exit status 0]
$ qvm-pci ls work
[exit status 0]
$ qvm-block ls -s work
dom0:loop6  :6  *e2e-if1-blk (auto-attach)
[exit status 0]
$ qvm-block ls -s e2e-if1-blk
dom0:loop6  :6  *e2e-if1-blk (auto-attach)
[exit status 0]
$ qvm-block ls -s dom0
dom0:loop6  :6                                                                   *e2e-if1-blk (auto-attach)
dom0:loop6  Block_Storage: hosted by dom0 /root/completion-20261212/IF1/blk.img
[exit status 0]
$ qvm-block ls -s
dom0:loop6  :6                                                                   *e2e-if1-blk (auto-attach)
dom0:loop6  Block_Storage: hosted by dom0 /root/completion-20261212/IF1/blk.img
[exit status 0]
$ qvm-block ls
dom0:loop6  Block_Storage: hosted by dom0 /root/completion-20261212/IF1/blk.img
[exit status 0]
$ qvm-usb ls -s work
[exit status 0]
```
</details>

<details><summary>After: 4.3.36 + this commit (4.3.36-1.if1lss.fc41), same commands</summary>

```
### host=dom0 boot_id=9bccaff0-3a90-4cdf-9acb-54751700579b date=2026-12-13T00:02:02Z (nested Qubes OS 4.3.2 lab, KSM on at L0)
installed before:
qubes-core-admin-client-4.3.36-1.if1klass.fc41.noarch
python3-qubesadmin-4.3.36-1.if1klass.fc41.noarch
rpm -V before: clean
68d0d2d440e5d3fecadf26a28c6142edd6464fc2c5e23770ec76528dc5a0df04  python3-qubesadmin-4.3.36-1.if1lss.fc41.noarch.rpm
96e9a40ff2c6e09a29befd14a184aea33ad735c7783505b957225ad15b10d667  qubes-core-admin-client-4.3.36-1.if1lss.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
python3-qubesadmin-4.3.36-1.if1lss.fc4########################################
qubes-core-admin-client-4.3.36-1.if1ls########################################
Cleaning up / removing...
qubes-core-admin-client-4.3.36-1.if1kl########################################
python3-qubesadmin-4.3.36-1.if1klass.f########################################
rpm -U rc=0
installed after:
qubes-core-admin-client-4.3.36-1.if1lss.fc41.noarch
python3-qubesadmin-4.3.36-1.if1lss.fc41.noarch
rpm -V after: clean

### host=dom0 boot_id=9bccaff0-3a90-4cdf-9acb-54751700579b date=2026-12-13T00:02:06Z (nested Qubes OS 4.3.2 lab, KSM on at L0)
qubes-core-admin-client-4.3.36-1.if1lss.fc41.noarch
python3-qubesadmin-4.3.36-1.if1lss.fc41.noarch
$ qvm-pci ls -s work
[exit status 0]
$ qvm-pci ls -s sys-net
[exit status 0]
$ qvm-pci ls -s e2e-if1-pci
dom0:00_1f.3  0x8086:0x2930::p0c0500  *e2e-if1-pci (required)
[exit status 0]
$ qvm-pci ls -s dom0
dom0:00_00.0  PCI_Bridge: Intel Corporation 82G33/G31/P35/P31 Express DRAM Controller
dom0:00_01.0  Display: unknown vendor unknown pci device
dom0:00_02.0  Storage: Red Hat, Inc. Virtio SCSI
dom0:00_03.0  Network: Intel Corporation 82574L Gigabit Network Connection
dom0:00_04.0  Communication controller: Red Hat, Inc. Virtio console
dom0:00_1f.0  PCI_Bridge: Intel Corporation 82801IB (ICH9) LPC Interface Controller
dom0:00_1f.2  Storage: Intel Corporation 82801IR/IO/IH (ICH9R/DO/DH) 6 port SATA Controller [AHCI mode]
dom0:00_1f.3  0x8086:0x2930::p0c0500                                                                     *e2e-if1-pci (required)
dom0:00_1f.3  PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller
[exit status 0]
$ qvm-pci ls -s
dom0:00_00.0  PCI_Bridge: Intel Corporation 82G33/G31/P35/P31 Express DRAM Controller
dom0:00_01.0  Display: unknown vendor unknown pci device
dom0:00_02.0  Storage: Red Hat, Inc. Virtio SCSI
dom0:00_03.0  Network: Intel Corporation 82574L Gigabit Network Connection
dom0:00_04.0  Communication controller: Red Hat, Inc. Virtio console
dom0:00_1f.0  PCI_Bridge: Intel Corporation 82801IB (ICH9) LPC Interface Controller
dom0:00_1f.2  Storage: Intel Corporation 82801IR/IO/IH (ICH9R/DO/DH) 6 port SATA Controller [AHCI mode]
dom0:00_1f.3  0x8086:0x2930::p0c0500                                                                     *e2e-if1-pci (required)
dom0:00_1f.3  PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller
[exit status 0]
$ qvm-pci ls
dom0:00_00.0  PCI_Bridge: Intel Corporation 82G33/G31/P35/P31 Express DRAM Controller
dom0:00_01.0  Display: unknown vendor unknown pci device
dom0:00_02.0  Storage: Red Hat, Inc. Virtio SCSI
dom0:00_03.0  Network: Intel Corporation 82574L Gigabit Network Connection
dom0:00_04.0  Communication controller: Red Hat, Inc. Virtio console
dom0:00_1f.0  PCI_Bridge: Intel Corporation 82801IB (ICH9) LPC Interface Controller
dom0:00_1f.2  Storage: Intel Corporation 82801IR/IO/IH (ICH9R/DO/DH) 6 port SATA Controller [AHCI mode]
dom0:00_1f.3  PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller
[exit status 0]
$ qvm-pci ls work
[exit status 0]
$ qvm-block ls -s work
[exit status 0]
$ qvm-block ls -s e2e-if1-blk
dom0:loop6  :6  *e2e-if1-blk (auto-attach)
[exit status 0]
$ qvm-block ls -s dom0
dom0:loop6  :6                                                                   *e2e-if1-blk (auto-attach)
dom0:loop6  Block_Storage: hosted by dom0 /root/completion-20261212/IF1/blk.img
[exit status 0]
$ qvm-block ls -s
dom0:loop6  :6                                                                   *e2e-if1-blk (auto-attach)
dom0:loop6  Block_Storage: hosted by dom0 /root/completion-20261212/IF1/blk.img
[exit status 0]
$ qvm-block ls
dom0:loop6  Block_Storage: hosted by dom0 /root/completion-20261212/IF1/blk.img
[exit status 0]
$ qvm-usb ls -s work
[exit status 0]

$ diff before.log after.log    # header lines excluded
2d1
< dom0:00_1f.3  0x8086:0x2930::p0c0500  *e2e-if1-pci (required)
5d3
< dom0:00_1f.3  0x8086:0x2930::p0c0500  *e2e-if1-pci (required)
45d42
< dom0:loop6  :6  *e2e-if1-blk (auto-attach)
```
</details>

<details><summary>Unit tests and lint</summary>

```
FAIL: test_007_list_assignments_of_other_vms (qubesadmin.tests.tools.qvm_device.TC_00_qvm_device.test_007_list_assignments_of_other_vms)
Do not list assignments where the selected qube is neither the
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/w/t2-main-plus-ls-s-test/qubesadmin/tests/tools/qvm_device.py", line 298, in test_007_list_assignments_of_other_vms
    self.assertEqual(
    ~~~~~~~~~~~~~~~~^
        buf.getvalue(),
        ^^^^^^^^^^^^^^^
        'test-vm1:dev1  any device  *test-vm2 (required)\n'
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
AssertionError: 'test[32 chars] (required)\ntest-vm1:dev2  any device  *test-vm3 (required)\n' != 'test[32 chars] (required)\n'
  test-vm1:dev1  any device  *test-vm2 (required)
- test-vm1:dev2  any device  *test-vm3 (required)
```

New test on main with only the test added: FAIL (above). On the PR head a266483 and the 4.3 backport: ok. test_001_list_assigned_required: ok on all of them.
Full run-tests in a Fedora 41 container: main 9bd168a and the PR head both "Ran 893 tests ... FAILED (failures=11, errors=1, skipped=25, expected failures=2)", the same 12 tests (qvm-clone appmenus and template import tests that need tools the container lacks).
pylint 4.2.0 (as in CI), mypy 2.4.1, black 26.12.0: nothing new compared with main.
</details>
