This still affects Qubes OS 4.3 for block devices that dom0 exposes itself, such as loop devices. For these devices the identity added by #9325 comes from the port name, so a required assignment attaches whatever device holds that name when the qube starts.

Reproduced on 4.3.2 (qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36) with two 16 MiB images that start with a marker:

```
image-A.img on /dev/loop6, image-B.img on /dev/loop7
$ qvm-block assign --required test-pvh dom0:loop6        # image-A
stored in qubes.xml: <device backend-domain="dom0" id="loop6" mode="required" identity=":6"/>

# both loop devices set up again in the other order, as after a reboot:
image-B.img now on /dev/loop6, image-A.img now on /dev/loop7
$ qvm-start test-pvh
$ qvm-block list test-pvh
dom0:loop6  Block_Storage: hosted by dom0 /var/tmp/blocktest/image-B.img  test-pvh (attached)
inside test-pvh, /dev/xvdi starts with: this is IMAGE-B
```

`BlockDevice.device_id` in `qubes/ext/block.py` returns `<parent identity>:<number>`, where the number is the trailing digits of the port name. A device under a USB parent gets a real identity from that parent. A top-level dom0 device (`loopN`, `dm-N`, `sdX`) has no parent, so its identity always matches the device that currently holds the port. I only ran the loop case; LVM volumes (`dm-N`) take the same code path. Selecting devices by UUID (#2272) would cover it. Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2cfcba11fdf08d5a9f893f0361efb27b67d301be/proofs/QubesOS__qubes-issues__3437-loop-identity/README.md

Affects 4.3.

Written with AI assistance.
