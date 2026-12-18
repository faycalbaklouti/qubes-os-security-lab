# qubes-issues#3437 on Qubes OS 4.3: a required block assignment follows the port name, not the device

A required (persistent) block assignment of a dom0 loop device attached a different image after the images were set up again in the other order. The identity that 4.3 stores with the assignment (`identity=":6"` for `loop6`) is derived from the port name, so it matches whatever device holds that name.

This record backs [our comment](https://github.com/QubesOS/qubes-issues/issues/3437#issuecomment-7664436710) of 13 December 2026 on [QubesOS/qubes-issues#3437](https://github.com/QubesOS/qubes-issues/issues/3437). The issue was reported in 2018, and marmarek wrote in November 2024 that #9325 would solve it. The device identity from #9325 doesn't help for block devices that dom0 exposes itself. As of 18 December 2026 the issue is open, and andrewdavidwong labelled it `affects-4.3` after the comment.

## Steps and result

1. Two 16 MiB image files start with the markers `this is IMAGE-A` and `this is IMAGE-B`. They are set up with `losetup -f --show`, image A on the lower loop number.
2. `qvm-block assign --required test-pvh dom0:loopN` for image A. qubes.xml stores `<device backend-domain="dom0" id="loopN" mode="required" identity=":N"/>`.
3. Both loop devices are removed and set up again in the other order, so image B now holds `loopN`.
4. `qvm-start test-pvh` exits 0. Then `qvm-block list test-pvh` shows `dom0:loopN ... image-B.img test-pvh (attached)`, and the qube reads `this is IMAGE-B` from `/dev/xvdi`.

<details>
<summary>The dom0 log of the run, unchanged (logs/block-3437-stock.log)</summary>

```text
== block-3437 start 2026-12-13T01:46:04Z host=dom0 boot_id=b4929fd1-61e5-4453-8f30-363265249253
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
01:46:04 image-A.img on /dev/loop6, image-B.img on /dev/loop7
-- qvm-block list dom0 (loop devices)
dom0:loop6  Block_Storage: hosted by dom0 /var/tmp/blocktest/image-A.img  
dom0:loop7  Block_Storage: hosted by dom0 /var/tmp/blocktest/image-B.img  
### 01:46:08 qvm-block assign --required test-pvh dom0:loop6   (image-A)
    exit code 0
-- assignment as stored in qubes.xml:
    <device backend-domain="dom0" id="loop6" mode="required" identity=":6"/>
### 01:46:08 the images are set up again in the other order (as after a reboot with a different setup order)
    image-B.img now on /dev/loop6, image-A.img now on /dev/loop7
dom0:loop6  Block_Storage: hosted by dom0 /var/tmp/blocktest/image-B.img  
dom0:loop7  Block_Storage: hosted by dom0 /var/tmp/blocktest/image-A.img  
### 01:46:14 qvm-start test-pvh
    exit code 0
-- qvm-block list test-pvh:
dom0:loop6  Block_Storage: hosted by dom0 /var/tmp/blocktest/image-B.img  test-pvh (attached)
-- what the qube sees on its extra disk:
    /dev/xvdi: this is IMAGE-B
unassign exit 0
== block-3437 end 2026-12-13T01:47:05Z
```

</details>

## Why

`BlockDevice.device_id` in `qubes/ext/block.py` (core-admin main `d6f47cb4`, same in 4.3.53) returns `<parent identity>:<number>`. The number is the trailing digits of the port name (`_get_possible_partition_number()`). Block devices under a USB parent get a real identity from that parent. Top-level dom0 devices (`loopN`, `dm-N`, `sdX`) have no parent, so their identity always matches the current holder of the port.

Only loop devices were tested. Code inspection shows LVM volumes (`dm-N`) use the same path. #2272 (select block devices by UUID) is the design that would cover it.

## Environment

Qubes OS 4.3.2 was installed in a KVM virtual machine. Its dom0 had the stock `qubes-core-dom0-4.3.53-1`, the current stable, and `qubes-core-admin-client-4.3.36-1`. The boot_id of that dom0 was `b4929fd1-61e5-4453-8f30-363265249253`. KSM was on in the host, and nothing here depends on timing or memory. The target is a throwaway PVH qube without network (`test-pvh`). Script: `scripts/07-block-3437.sh`.

## Files

- [`logs/block-3437-stock.log`](logs/block-3437-stock.log): the dom0 log of the run
- [`scripts/07-block-3437.sh`](scripts/07-block-3437.sh): the script that ran

The qube name is shortened from the lab name, from `e2e-…` to `test-…`. The script is the one that ran, with that name changed.

Written with AI assistance: AI agents ran this test, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
