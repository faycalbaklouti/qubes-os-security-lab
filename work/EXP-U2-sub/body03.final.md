A block device that its backend reports read-only (`mode=r`) is attached writable when it comes from a `qvm-block assign --required` assignment. `qvm-block attach` and auto-attach go through `pre_attachment_internal()`, which forces `read-only=yes` for such a device. A required device goes straight into the libvirt config at start, and `block.xml` only looks at the `read-only` option. This adds `or device.mode == 'r'` to that condition.

The write only lands when the backend's read-only state is the block-layer flag (`blockdev --setro`). With `losetup -r`, the loop driver refuses the write anyway.

Tested on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off in dom0) with `qubes-core-dom0-4.3.53-1` and the same package rebuilt with only this template line. The backend is a throwaway qube with a loop device set read-only by `blockdev --setro` (`QubesDB mode=r`). The qube has a required assignment for it:

| | stock 4.3.53 | with this change |
|---|---|---|
| `<readonly/>` in the domain XML | missing | present |
| `/sys/block/xvdi/ro` in the qube | `0` | `1` |
| `echo GUEST-WROTE \| dd of=/dev/xvdi` | `12 bytes copied` | `Operation not permitted` |
| backing file afterwards | `GUEST-WROTE` | `RW-ORIGINAL` |

With the patched package, manual read-write and `--ro` attach, a required writable device (also after a restart), required with `--ro`, and auto-attach behave as before. The new test fails with the template from `main`, and `qubes.tests.devices_block` passes 57/57 with the change. The template is the same on `main`, `release4.3` and `v4.3.53`.

A required assignment can also take a device from another running qube that has it attached. That case isn't touched here, because #840 already refuses a required device that isn't free at start. Raw logs, build script and RPM checksum are in the [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a11cde0bd004b06e66046526b533b04fc46a7807/proofs/QubesOS__qubes-core-admin__required-block-ro-and-busy/README.md).

<details><summary>Before and after: required assignment of a read-only device, stock 4.3.53 then with this change (bare metal, KSM off)</summary>

```text
host=bare-metal host 2 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date=2026-12-12T16:54:26Z xen=4.19.6 dom0_kernel=6.18.66-2.qubes.fc41.x86_64 dom0_KSM_run=0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
##### required block assignment of a device its backend reports read-only (QubesDB mode=r)
[e2e-u2s-usb]# losetup -D; sleep 1; truncate -s 64M /root/rw.img; echo RW-ORIGINAL | dd of=/root/rw.img conv=notrunc status=none; losetup /dev/loop1 /root/rw.img; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"
loop1: sysfs ro=0 QubesDB mode=w
[exit 0]
[e2e-u2s-usb]# blockdev --setro /dev/loop1; udevadm trigger --action=change /dev/loop1; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"
loop1: sysfs ro=1 QubesDB mode=r
[exit 0]
## A1. manual attach (reference behaviour)
$ qvm-start e2e-u2s-fe
[exit 0]
$ qvm-block attach e2e-u2s-fe e2e-u2s-usb:loop1 -o read-only=no
Error: This device can be attached only read-only
[exit 1]
$ qvm-block attach e2e-u2s-fe e2e-u2s-usb:loop1
[exit 0]
$ qvm-block list e2e-u2s-usb
e2e-u2s-usb:loop1  Block_Storage: hosted by e2e-u2s-usb /root/rw.img  e2e-u2s-fe (attached: read-only=yes, frontend-dev=xvdi)
[exit 0]
[e2e-u2s-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo GUEST-WROTE | dd of=/dev/xvdi conv=notrunc oflag=direct 2>&1 | grep -E "error|copied"
xvdi ro=1
dd: error writing '/dev/xvdi': Operation not permitted
0 bytes copied, 0.00108204 s, 0.0 kB/s
[exit 0]
[e2e-u2s-usb]# echo 3 > /proc/sys/vm/drop_caches; echo "backing file starts with: $(head -c 11 /root/rw.img)"
backing file starts with: RW-ORIGINAL
[exit 0]
$ qvm-block detach e2e-u2s-fe e2e-u2s-usb:loop1
[exit 0]
## A2. the same device as a required assignment
$ qvm-block assign --required e2e-u2s-fe e2e-u2s-usb:loop1
[exit 0]
$ qvm-start e2e-u2s-fe
[exit 0]
$ qvm-block list e2e-u2s-usb
e2e-u2s-usb:loop1  Block_Storage: hosted by e2e-u2s-usb /root/rw.img  e2e-u2s-fe (attached)
[exit 0]
$ virsh -c xen dumpxml e2e-u2s-fe   (disk element of loop1)
    <disk type='block' device='disk'>
      <driver name='phy' type='raw'/>
      <source dev='/dev/loop1'/>
      <backenddomain name='e2e-u2s-usb'/>
      <script path='/etc/xen/scripts/qubes-block'/>
      <target dev='xvdi' bus='xen'/>
    </disk>
[e2e-u2s-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo GUEST-WROTE | dd of=/dev/xvdi conv=notrunc oflag=direct 2>&1 | grep -E "error|copied"
xvdi ro=0
12 bytes copied, 0.00395515 s, 3.0 kB/s
[exit 0]
[e2e-u2s-usb]# echo 3 > /proc/sys/vm/drop_caches; echo "backing file starts with: $(head -c 11 /root/rw.img)"
backing file starts with: GUEST-WROTE
[exit 0]
[e2e-u2s-usb]# blockdev --setrw /dev/loop1
[exit 0]

host=bare-metal host 2 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date=2026-12-12T16:54:55Z xen=4.19.6 dom0_kernel=6.18.66-2.qubes.fc41.x86_64 dom0_KSM_run=0
qubes-core-dom0-4.3.53-1.u2sro.fc41.noarch
qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
##### required block assignment of a device its backend reports read-only (QubesDB mode=r)
[e2e-u2s-usb]# losetup -D; sleep 1; truncate -s 64M /root/rw.img; echo RW-ORIGINAL | dd of=/root/rw.img conv=notrunc status=none; losetup /dev/loop1 /root/rw.img; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"
loop1: sysfs ro=0 QubesDB mode=w
[exit 0]
[e2e-u2s-usb]# blockdev --setro /dev/loop1; udevadm trigger --action=change /dev/loop1; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"
loop1: sysfs ro=1 QubesDB mode=r
[exit 0]
## A1. manual attach (reference behaviour)
$ qvm-start e2e-u2s-fe
[exit 0]
$ qvm-block attach e2e-u2s-fe e2e-u2s-usb:loop1 -o read-only=no
Error: This device can be attached only read-only
[exit 1]
$ qvm-block attach e2e-u2s-fe e2e-u2s-usb:loop1
[exit 0]
$ qvm-block list e2e-u2s-usb
e2e-u2s-usb:loop1  Block_Storage: hosted by e2e-u2s-usb /root/rw.img  e2e-u2s-fe (attached: read-only=yes, frontend-dev=xvdi)
[exit 0]
[e2e-u2s-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo GUEST-WROTE | dd of=/dev/xvdi conv=notrunc oflag=direct 2>&1 | grep -E "error|copied"
xvdi ro=1
dd: error writing '/dev/xvdi': Operation not permitted
0 bytes copied, 0.0010216 s, 0.0 kB/s
[exit 0]
[e2e-u2s-usb]# echo 3 > /proc/sys/vm/drop_caches; echo "backing file starts with: $(head -c 11 /root/rw.img)"
backing file starts with: RW-ORIGINAL
[exit 0]
$ qvm-block detach e2e-u2s-fe e2e-u2s-usb:loop1
[exit 0]
## A2. the same device as a required assignment
$ qvm-block assign --required e2e-u2s-fe e2e-u2s-usb:loop1
[exit 0]
$ qvm-start e2e-u2s-fe
[exit 0]
$ qvm-block list e2e-u2s-usb
e2e-u2s-usb:loop1  Block_Storage: hosted by e2e-u2s-usb /root/rw.img  e2e-u2s-fe (attached)
[exit 0]
$ virsh -c xen dumpxml e2e-u2s-fe   (disk element of loop1)
    <disk type='block' device='disk'>
      <driver name='phy' type='raw'/>
      <source dev='/dev/loop1'/>
      <backenddomain name='e2e-u2s-usb'/>
      <script path='/etc/xen/scripts/qubes-block'/>
      <target dev='xvdi' bus='xen'/>
      <readonly/>
    </disk>
[e2e-u2s-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo GUEST-WROTE | dd of=/dev/xvdi conv=notrunc oflag=direct 2>&1 | grep -E "error|copied"
xvdi ro=1
dd: error writing '/dev/xvdi': Operation not permitted
0 bytes copied, 0.00104395 s, 0.0 kB/s
[exit 0]
[e2e-u2s-usb]# echo 3 > /proc/sys/vm/drop_caches; echo "backing file starts with: $(head -c 11 /root/rw.img)"
backing file starts with: RW-ORIGINAL
[exit 0]
[e2e-u2s-usb]# blockdev --setrw /dev/loop1
[exit 0]
```

</details>

<details><summary>Regression with this change, and unit tests</summary>

```text
host=bare-metal host 2 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date=2026-12-12T16:55:17Z xen=4.19.6 dom0_kernel=6.18.66-2.qubes.fc41.x86_64 dom0_KSM_run=0
qubes-core-dom0-4.3.53-1.u2sro.fc41.noarch
qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
##### EXP-U2-03 regression: normal block device use
[e2e-u2s-usb]# losetup -D; sleep 1; truncate -s 64M /root/rw.img; echo RW-ORIGINAL | dd of=/root/rw.img conv=notrunc status=none; losetup /dev/loop1 /root/rw.img; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"
loop1: sysfs ro=0 QubesDB mode=w
[exit 0]
### R1. manual read-write attach, write, detach
$ qvm-start e2e-u2s-fe
[exit 0]
$ qvm-block attach e2e-u2s-fe e2e-u2s-usb:loop1
[exit 0]
$ qvm-block list e2e-u2s-usb
e2e-u2s-usb:loop1  Block_Storage: hosted by e2e-u2s-usb /root/rw.img  e2e-u2s-fe (attached: read-only=no, frontend-dev=xvdi)
[exit 0]
[e2e-u2s-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo MANUAL-RW-- | dd of=/dev/xvdi conv=notrunc oflag=direct status=none; sync
xvdi ro=0
[exit 0]
[e2e-u2s-usb]# echo 3 > /proc/sys/vm/drop_caches; echo "backing file starts with: $(head -c 11 /root/rw.img)"
backing file starts with: MANUAL-RW--
[exit 0]
$ qvm-block detach e2e-u2s-fe e2e-u2s-usb:loop1
[exit 0]
### R2. manual attach with --ro
$ qvm-block attach --ro e2e-u2s-fe e2e-u2s-usb:loop1
[exit 0]
[e2e-u2s-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"
xvdi ro=1
[exit 0]
$ qvm-block detach e2e-u2s-fe e2e-u2s-usb:loop1
[exit 0]
### R3. required assignment of a free writable device: qube starts, device is writable; restart works
$ qvm-block assign --required e2e-u2s-fe e2e-u2s-usb:loop1
[exit 0]
$ qvm-start e2e-u2s-fe
[exit 0]
$ qvm-block list e2e-u2s-usb
e2e-u2s-usb:loop1  Block_Storage: hosted by e2e-u2s-usb /root/rw.img  e2e-u2s-fe (attached)
[exit 0]
[e2e-u2s-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo REQUIRED-RW | dd of=/dev/xvdi conv=notrunc oflag=direct status=none; sync
xvdi ro=0
[exit 0]
[e2e-u2s-usb]# echo 3 > /proc/sys/vm/drop_caches; echo "backing file starts with: $(head -c 11 /root/rw.img)"
backing file starts with: REQUIRED-RW
[exit 0]
$ qvm-shutdown --wait e2e-u2s-fe
[exit 0]
$ qvm-start e2e-u2s-fe
[exit 0]
[e2e-u2s-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; head -c 11 /dev/xvdi; echo
xvdi ro=0
REQUIRED-RW
[exit 0]
### R4. required assignment with read-only=yes on a writable device
$ qvm-block assign --required --ro e2e-u2s-fe e2e-u2s-usb:loop1
[exit 0]
$ qvm-start e2e-u2s-fe
[exit 0]
[e2e-u2s-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"
xvdi ro=1
[exit 0]
### R5. auto-attach assignment still attaches at start
$ qvm-block assign e2e-u2s-fe e2e-u2s-usb:loop1
[exit 0]
$ qvm-start e2e-u2s-fe
[exit 0]
$ qvm-block list e2e-u2s-usb
e2e-u2s-usb:loop1  Block_Storage: hosted by e2e-u2s-usb /root/rw.img  e2e-u2s-fe (attached)
[exit 0]
$ qvm-block list e2e-u2s-usb
e2e-u2s-usb:loop1  Block_Storage: hosted by e2e-u2s-usb /root/rw.img  
[exit 0]

tree: qubes-core-admin 5a27130c (this PR) on upstream main d6f47cb4; nested-lab dom0 (KSM on at L0), boot_id=67a87fa9-1d40-4abe-a6a0-7488be1aa60a, python3 3.13.9
$ python3 -m unittest qubes.tests.devices_block
Ran 57 tests in 1.863s

OK

--- templates/libvirt/devices/block.xml from main d6f47cb4, same test:
$ python3 -m unittest -v qubes.tests.devices_block -k test_084
qubes.tests.devices_block/TC_00_Block/test_084_required_read_only_device_xml ... /root/e2e/exp-u2-sub/core/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
FAIL: qubes.tests.devices_block/TC_00_Block/test_084_required_read_only_device_xml
  File "/root/e2e/exp-u2-sub/core/qubes/tests/devices_block.py", line 1400, in test_084_required_read_only_device_xml
AssertionError: '<readonly />' not found in '<disk type="block" device="disk">\n    <driver name="phy" />\n    <source dev="/dev/sda" />\n    <target dev="xvdi" />\n    <backenddomain name="sys-usb" />\n    <script path="/etc/xen/scripts/qubes-block" />\n</disk>'
Ran 1 test in 0.037s
FAILED (failures=1)
```

</details>

Written with AI assistance.
