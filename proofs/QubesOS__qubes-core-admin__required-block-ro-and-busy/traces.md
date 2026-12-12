<details><summary>Before: stock qubes-core-dom0-4.3.53-1 (bare metal, KSM off)</summary>

```text
host=bare-metal host 2 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date=2026-12-12T16:24:30Z xen=4.19.6 dom0_kernel=6.18.66-2.qubes.fc41.x86_64 dom0_KSM_run=0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
##### EXP-U2-03: block device assigned with --required
[e2e-u2v-usb]# losetup -D; sleep 1; truncate -s 64M /root/rw.img; echo RW-ORIGINAL | dd of=/root/rw.img conv=notrunc status=none; losetup /dev/loop1 /root/rw.img; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"
loop1: sysfs ro=0 QubesDB mode=w
[exit 0]
### A. device that its backend reports read-only (QubesDB mode=r)
[e2e-u2v-usb]# blockdev --setro /dev/loop1; udevadm trigger --action=change /dev/loop1; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"
loop1: sysfs ro=1 QubesDB mode=r
[exit 0]
## A1. manual attach (reference behaviour)
$ qvm-start e2e-u2v-fe
[exit 0]
$ qvm-block attach e2e-u2v-fe e2e-u2v-usb:loop1 -o read-only=no
Error: This device can be attached only read-only
[exit 1]
$ qvm-block attach e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
$ qvm-block list e2e-u2v-usb
e2e-u2v-usb:loop1  Block_Storage: hosted by e2e-u2v-usb /root/rw.img  e2e-u2v-fe (attached: read-only=yes, frontend-dev=xvdi)
[exit 0]
[e2e-u2v-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo GUEST-WROTE | dd of=/dev/xvdi conv=notrunc oflag=direct 2>&1 | grep -E "error|copied"
xvdi ro=1
dd: error writing '/dev/xvdi': Operation not permitted
0 bytes copied, 0.000797642 s, 0.0 kB/s
[exit 0]
[e2e-u2v-usb]# echo 3 > /proc/sys/vm/drop_caches; echo "backing file starts with: $(head -c 11 /root/rw.img)"
backing file starts with: RW-ORIGINAL
[exit 0]
$ qvm-block detach e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
## A2. the same device as a required assignment
$ qvm-block assign --required e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
$ qvm-start e2e-u2v-fe
[exit 0]
$ qvm-block list e2e-u2v-usb
e2e-u2v-usb:loop1  Block_Storage: hosted by e2e-u2v-usb /root/rw.img  e2e-u2v-fe (attached)
[exit 0]
$ virsh -c xen dumpxml e2e-u2v-fe   (disk element of loop1)
    <disk type='block' device='disk'>
      <driver name='phy' type='raw'/>
      <source dev='/dev/loop1'/>
      <backenddomain name='e2e-u2v-usb'/>
      <script path='/etc/xen/scripts/qubes-block'/>
      <target dev='xvdi' bus='xen'/>
    </disk>
[e2e-u2v-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo GUEST-WROTE | dd of=/dev/xvdi conv=notrunc oflag=direct 2>&1 | grep -E "error|copied"
xvdi ro=0
12 bytes copied, 0.00435935 s, 2.8 kB/s
[exit 0]
[e2e-u2v-usb]# echo 3 > /proc/sys/vm/drop_caches; echo "backing file starts with: $(head -c 11 /root/rw.img)"
backing file starts with: GUEST-WROTE
[exit 0]
### B. writable device in use by e2e-u2v-b2, then e2e-u2v-fe (required assignment for the same device) is started
[e2e-u2v-usb]# blockdev --setrw /dev/loop1; udevadm trigger --action=change /dev/loop1; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"
loop1: sysfs ro=0 QubesDB mode=w
[exit 0]
[e2e-u2v-usb]# echo RW-ORIGINAL | dd of=/dev/loop1 conv=notrunc status=none; sync
[exit 0]
$ qvm-block attach e2e-u2v-b2 e2e-u2v-usb:loop1
[exit 0]
[e2e-u2v-b2]# mkfs.ext4 -q -F /dev/xvdi && mkdir -p /mnt/t && mount /dev/xvdi /mnt/t && echo data-of-b2 > /mnt/t/file && sync && findmnt -n -o SOURCE,TARGET,FSTYPE /mnt/t
/dev/xvdi /mnt/t ext4
[exit 0]
[16:25:13] before: qvm-block list: [e2e-u2v-b2 (attached: read-only=no, frontend-dev=xvdi)]  vbd in e2e-u2v-b2: 1  vbd in e2e-u2v-fe: 0
$ qvm-block assign --required e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
$ qvm-start e2e-u2v-fe
[exit 0]
[16:25:28] after qvm-start e2e-u2v-fe: qvm-block list: [e2e-u2v-fe (attached)]  vbd in e2e-u2v-b2: 0  vbd in e2e-u2v-fe: 1
$ qvm-ls --raw-data --fields name,state e2e-u2v-fe e2e-u2v-b2
e2e-u2v-b2|Running
e2e-u2v-fe|Running
[exit 0]
[e2e-u2v-b2]# ls -l /dev/xvdi 2>&1; echo more-from-b2 > /mnt/t/more; sync; cat /mnt/t/more; dmesg | grep -E "xvdi|vbd-51840|I/O error" | tail -4
ls: cannot access '/dev/xvdi': No such file or directory
/bin/bash: line 1: /mnt/t/more: Input/output error
cat: /mnt/t/more: No such file or directory
[   33.904854] Aborting journal on device xvdi-8.
[   33.904865] Buffer I/O error on dev xvdi, logical block 16385, lost sync page write
[   33.904877] JBD2: I/O error when updating journal superblock for xvdi-8.
[   33.913153] vbd vbd-51840: xenbus: device forcefully removed from xenstore
[exit 0]
[e2e-u2v-fe]# lsblk -no NAME,RO,SIZE,FSTYPE /dev/xvdi 2>&1
xvdi 0   64M ext4
[exit 0]
### qubesd journal for this test
### cleanup
$ qvm-block list e2e-u2v-usb
e2e-u2v-usb:loop1  Block_Storage: hosted by e2e-u2v-usb /root/rw.img  
[exit 0]
```

</details>

<details><summary>After: patched qubes-core-dom0-4.3.53-1.u2vcore (bare metal, KSM off)</summary>

```text
host=bare-metal host 2 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date=2026-12-12T16:31:19Z xen=4.19.6 dom0_kernel=6.18.66-2.qubes.fc41.x86_64 dom0_KSM_run=0
qubes-core-dom0-4.3.53-1.u2vcore.fc41.noarch
qubes-usb-proxy-dom0-4.3.6-1.u2vusb.fc41.noarch
python3-qubesadmin-4.3.36-1.u2vcli.fc41.noarch
qubes-core-admin-client-4.3.36-1.u2vcli.fc41.noarch
##### EXP-U2-03: block device assigned with --required
[e2e-u2v-usb]# losetup -D; sleep 1; truncate -s 64M /root/rw.img; echo RW-ORIGINAL | dd of=/root/rw.img conv=notrunc status=none; losetup /dev/loop1 /root/rw.img; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"
loop1: sysfs ro=0 QubesDB mode=w
[exit 0]
### A. device that its backend reports read-only (QubesDB mode=r)
[e2e-u2v-usb]# blockdev --setro /dev/loop1; udevadm trigger --action=change /dev/loop1; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"
loop1: sysfs ro=1 QubesDB mode=r
[exit 0]
## A1. manual attach (reference behaviour)
$ qvm-start e2e-u2v-fe
[exit 0]
$ qvm-block attach e2e-u2v-fe e2e-u2v-usb:loop1 -o read-only=no
Error: This device can be attached only read-only
[exit 1]
$ qvm-block attach e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
$ qvm-block list e2e-u2v-usb
e2e-u2v-usb:loop1  Block_Storage: hosted by e2e-u2v-usb /root/rw.img  e2e-u2v-fe (attached: read-only=yes, frontend-dev=xvdi)
[exit 0]
[e2e-u2v-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo GUEST-WROTE | dd of=/dev/xvdi conv=notrunc oflag=direct 2>&1 | grep -E "error|copied"
xvdi ro=1
dd: error writing '/dev/xvdi': Operation not permitted
0 bytes copied, 0.00107361 s, 0.0 kB/s
[exit 0]
[e2e-u2v-usb]# echo 3 > /proc/sys/vm/drop_caches; echo "backing file starts with: $(head -c 11 /root/rw.img)"
backing file starts with: RW-ORIGINAL
[exit 0]
$ qvm-block detach e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
## A2. the same device as a required assignment
$ qvm-block assign --required e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
$ qvm-start e2e-u2v-fe
[exit 0]
$ qvm-block list e2e-u2v-usb
e2e-u2v-usb:loop1  Block_Storage: hosted by e2e-u2v-usb /root/rw.img  e2e-u2v-fe (attached)
[exit 0]
$ virsh -c xen dumpxml e2e-u2v-fe   (disk element of loop1)
    <disk type='block' device='disk'>
      <driver name='phy' type='raw'/>
      <source dev='/dev/loop1'/>
      <backenddomain name='e2e-u2v-usb'/>
      <script path='/etc/xen/scripts/qubes-block'/>
      <target dev='xvdi' bus='xen'/>
      <readonly/>
    </disk>
[e2e-u2v-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo GUEST-WROTE | dd of=/dev/xvdi conv=notrunc oflag=direct 2>&1 | grep -E "error|copied"
xvdi ro=1
dd: error writing '/dev/xvdi': Operation not permitted
0 bytes copied, 0.000379959 s, 0.0 kB/s
[exit 0]
[e2e-u2v-usb]# echo 3 > /proc/sys/vm/drop_caches; echo "backing file starts with: $(head -c 11 /root/rw.img)"
backing file starts with: RW-ORIGINAL
[exit 0]
### B. writable device in use by e2e-u2v-b2, then e2e-u2v-fe (required assignment for the same device) is started
[e2e-u2v-usb]# blockdev --setrw /dev/loop1; udevadm trigger --action=change /dev/loop1; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"
loop1: sysfs ro=0 QubesDB mode=w
[exit 0]
[e2e-u2v-usb]# echo RW-ORIGINAL | dd of=/dev/loop1 conv=notrunc status=none; sync
[exit 0]
$ qvm-block attach e2e-u2v-b2 e2e-u2v-usb:loop1
[exit 0]
[e2e-u2v-b2]# mkfs.ext4 -q -F /dev/xvdi && mkdir -p /mnt/t && mount /dev/xvdi /mnt/t && echo data-of-b2 > /mnt/t/file && sync && findmnt -n -o SOURCE,TARGET,FSTYPE /mnt/t
/dev/xvdi /mnt/t ext4
[exit 0]
[16:31:47] before: qvm-block list: [e2e-u2v-b2 (attached: read-only=no, frontend-dev=xvdi)]  vbd in e2e-u2v-b2: 1  vbd in e2e-u2v-fe: 0
$ qvm-block assign --required e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
$ qvm-start e2e-u2v-fe
Error: "'Device e2e-u2v-usb:loop1::1 already attached to e2e-u2v-b2'"
[exit 1]
[16:31:55] after qvm-start e2e-u2v-fe: qvm-block list: [e2e-u2v-b2 (attached: read-only=no, frontend-dev=xvdi)]  vbd in e2e-u2v-b2: 1  vbd in e2e-u2v-fe: 0
$ qvm-ls --raw-data --fields name,state e2e-u2v-fe e2e-u2v-b2
e2e-u2v-b2|Running
e2e-u2v-fe|Halted
[exit 0]
[e2e-u2v-b2]# ls -l /dev/xvdi 2>&1; echo more-from-b2 > /mnt/t/more; sync; cat /mnt/t/more; dmesg | grep -E "xvdi|vbd-51840|I/O error" | tail -4
brw-rw----. 1 root disk 202, 128 Dec 12 16:31 /dev/xvdi
more-from-b2
[   33.913153] vbd vbd-51840: xenbus: device forcefully removed from xenstore
[   50.557296] EXT4-fs (xvdi): unmounting filesystem 8fbbf0dd-82d1-4726-a0e9-bc1f484ba1f9.
[  422.196315] blkfront: xvdi: flush diskcache: enabled; persistent grants: enabled; indirect descriptors: enabled; bounce buffer: enabled
[  425.471752] EXT4-fs (xvdi): mounted filesystem c5c83b72-a24c-41a6-8810-e35729defec3 r/w with ordered data mode. Quota mode: none.
[exit 0]
### qubesd journal for this test
    Dec 12 16:31:47 bare-metal host 2 qubesd[331403]: ERROR: vm.e2e-u2v-fe: Start failed: 'Device e2e-u2v-usb:loop1::1 already attached to e2e-u2v-b2'
### cleanup
$ qvm-block list e2e-u2v-usb
e2e-u2v-usb:loop1  Block_Storage: hosted by e2e-u2v-usb /root/rw.img  
[exit 0]
```

</details>

<details><summary>Regression: normal block device use with the patched package</summary>

```text
host=bare-metal host 2 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date=2026-12-12T16:31:56Z xen=4.19.6 dom0_kernel=6.18.66-2.qubes.fc41.x86_64 dom0_KSM_run=0
qubes-core-dom0-4.3.53-1.u2vcore.fc41.noarch
qubes-usb-proxy-dom0-4.3.6-1.u2vusb.fc41.noarch
python3-qubesadmin-4.3.36-1.u2vcli.fc41.noarch
qubes-core-admin-client-4.3.36-1.u2vcli.fc41.noarch
##### EXP-U2-03 regression: normal block device use
[e2e-u2v-usb]# losetup -D; sleep 1; truncate -s 64M /root/rw.img; echo RW-ORIGINAL | dd of=/root/rw.img conv=notrunc status=none; losetup /dev/loop1 /root/rw.img; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"
loop1: sysfs ro=0 QubesDB mode=w
[exit 0]
### R1. manual read-write attach, write, detach
$ qvm-start e2e-u2v-fe
[exit 0]
$ qvm-block attach e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
$ qvm-block list e2e-u2v-usb
e2e-u2v-usb:loop1  Block_Storage: hosted by e2e-u2v-usb /root/rw.img  e2e-u2v-fe (attached: read-only=no, frontend-dev=xvdi)
[exit 0]
[e2e-u2v-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo MANUAL-RW-- | dd of=/dev/xvdi conv=notrunc oflag=direct status=none; sync
xvdi ro=0
[exit 0]
[e2e-u2v-usb]# echo 3 > /proc/sys/vm/drop_caches; echo "backing file starts with: $(head -c 11 /root/rw.img)"
backing file starts with: MANUAL-RW--
[exit 0]
$ qvm-block detach e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
### R2. manual attach with --ro
$ qvm-block attach --ro e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
[e2e-u2v-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"
xvdi ro=1
[exit 0]
$ qvm-block detach e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
### R3. required assignment of a free writable device: qube starts, device is writable; restart works
$ qvm-block assign --required e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
$ qvm-start e2e-u2v-fe
[exit 0]
$ qvm-block list e2e-u2v-usb
e2e-u2v-usb:loop1  Block_Storage: hosted by e2e-u2v-usb /root/rw.img  e2e-u2v-fe (attached)
[exit 0]
[e2e-u2v-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo REQUIRED-RW | dd of=/dev/xvdi conv=notrunc oflag=direct status=none; sync
xvdi ro=0
[exit 0]
[e2e-u2v-usb]# echo 3 > /proc/sys/vm/drop_caches; echo "backing file starts with: $(head -c 11 /root/rw.img)"
backing file starts with: REQUIRED-RW
[exit 0]
$ qvm-shutdown --wait e2e-u2v-fe
[exit 0]
$ qvm-start e2e-u2v-fe
[exit 0]
[e2e-u2v-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; head -c 11 /dev/xvdi; echo
xvdi ro=0
REQUIRED-RW
[exit 0]
### R4. required assignment with read-only=yes on a writable device
$ qvm-block assign --required --ro e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
$ qvm-start e2e-u2v-fe
[exit 0]
[e2e-u2v-fe]# echo "xvdi ro=$(cat /sys/block/xvdi/ro)"
xvdi ro=1
[exit 0]
### R5. auto-attach assignment still attaches at start
$ qvm-block assign e2e-u2v-fe e2e-u2v-usb:loop1
[exit 0]
$ qvm-start e2e-u2v-fe
[exit 0]
$ qvm-block list e2e-u2v-usb
e2e-u2v-usb:loop1  Block_Storage: hosted by e2e-u2v-usb /root/rw.img  e2e-u2v-fe (attached)
[exit 0]
$ qvm-block list e2e-u2v-usb
e2e-u2v-usb:loop1  Block_Storage: hosted by e2e-u2v-usb /root/rw.img  
[exit 0]
```

</details>

<details><summary>Unit: new tests on unpatched main (fail), qubes.tests.devices_block with the patch (58/58)</summary>

```text
--- new tests on unpatched main d6f47cb4
tree: qubes-core-admin u2v-main 3fb90ddd on upstream main d6f47cb4
$ python3 -m unittest -v qubes.tests.devices_block -k test_084 -k test_085
qubes.tests.devices_block/TC_00_Block/test_084_on_pre_start_required_already_attached ... /root/e2e/exp-u2-ver/src/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
ERROR
qubes.tests.devices_block/TC_00_Block/test_085_required_read_only_device_xml ... FAIL

======================================================================
ERROR: qubes.tests.devices_block/TC_00_Block/test_084_on_pre_start_required_already_attached
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/e2e/exp-u2-ver/src/qubes-core-admin/qubes/tests/devices_block.py", line 1416, in test_084_on_pre_start_required_already_attached
    self.ext.on_domain_pre_start(other, None)
    ^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AttributeError: 'BlockDeviceExtension' object has no attribute 'on_domain_pre_start'. Did you mean: 'on_domain_start'?

======================================================================
FAIL: qubes.tests.devices_block/TC_00_Block/test_085_required_read_only_device_xml
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/e2e/exp-u2-ver/src/qubes-core-admin/qubes/tests/devices_block.py", line 1433, in test_085_required_read_only_device_xml
    self.assertIn("<readonly />", device_xml)
    ~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: '<readonly />' not found in '<disk type="block" device="disk">\n    <driver name="phy" />\n    <source dev="/dev/sda" />\n    <target dev="xvdi" />\n    <backenddomain name="sys-usb" />\n    <script path="/etc/xen/scripts/qubes-block" />\n</disk>'

----------------------------------------------------------------------
Ran 2 tests in 0.064s

FAILED (failures=1, errors=1)

--- with the patch
tree: qubes-core-admin u2v-main 3fb90ddd on upstream main d6f47cb4
$ python3 -m unittest qubes.tests.devices_block
/root/e2e/exp-u2-ver/src/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
..........................................................
----------------------------------------------------------------------
Ran 58 tests in 1.692s

OK
```

</details>
