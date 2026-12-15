Affects 4.3.

The device identity from #9325 doesn't help for block devices that dom0 exposes itself, such as loop devices. Their identity is derived from the port name, so a required assignment attaches whatever device holds that name when the qube starts.

Reproduced on Qubes OS 4.3.2 (qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36) with two 16 MiB images that each start with a marker. With image A on `loop6`, `qvm-block assign --required test-pvh dom0:loop6` stored:

```
-- assignment as stored in qubes.xml:
    <device backend-domain="dom0" id="loop6" mode="required" identity=":6"/>
```

After both images were set up again in the other order, as after a reboot, `qvm-start test-pvh` attached image B:

```
-- qvm-block list test-pvh:
dom0:loop6  Block_Storage: hosted by dom0 /var/tmp/blocktest/image-B.img  test-pvh (attached)
-- what the qube sees on its extra disk:
    /dev/xvdi: this is IMAGE-B
```

`BlockDevice.device_id` in `qubes/ext/block.py` returns `<parent identity>:<number>`, where the number is the trailing digits of the port name. A device under a USB parent gets a real identity from that parent, but a top-level dom0 device such as `loopN` or `dm-N` has no parent. I only ran the loop case; LVM volumes (`dm-N`, as in the original report) take the same code path. Selecting devices by UUID (#2272) would cover it.

<details><summary>Full dom0 log of the run</summary>

```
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

Script and log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2cfcba11fdf08d5a9f893f0361efb27b67d301be/proofs/QubesOS__qubes-issues__3437-loop-identity/README.md

Written with AI assistance.
