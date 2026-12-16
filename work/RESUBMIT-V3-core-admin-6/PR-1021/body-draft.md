A qube can write to a block device that its backend qube offers read-only, if the device comes from a required assignment (`qvm-block assign --required`) that doesn't say `read-only=yes`. This happens when the qube starts. With a loop device made read-only with `blockdev --setro`, the write lands in the backing file. Dynamic attach doesn't have this problem: it makes such a device read-only and refuses `read-only=no`.

Dynamic attach applies the device's mode in `pre_attachment_internal()`. A required device never goes through that function. Instead, `xen.xml` renders it into the libvirt config at qube start, using only the options of its assignment.

With this change, `xen.xml` adds `read-only=yes` to a copy of the options of a required block device in mode r. The stored assignment stays the same. I put the check there and not in `devices/block.xml`, because qubesd also renders `block.xml` on detach.

One limit is visible to users. At qube start, such a device is attached read-only even if the assignment says `read-only=no`. Dynamic attach refuses that combination with an error, but I think refusing to start the qube would change more than the bug does.

release4.3 has the same bug.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on 14 Dec on Qubes OS 4.3.2 in a nested KVM lab, first with stock qubes-core-dom0 4.3.53, then with the same version rebuilt with the three template lines, then with stock again. A backend qube offered a loop device made read-only with `blockdev --setro`, and a frontend qube got it through a required assignment. On stock, the frontend's write reached the backing file, with or without `-o read-only=no`. With the change, the libvirt config had `<readonly/>`, the write failed with "Operation not permitted", and the file stayed unchanged. Attach and detach of a writable device, `--ro`, a required writable device across a restart, and auto-attach at start behaved the same with both packages. `test_617` fails with the template of main. I didn't test real hardware, HVM qubes, or a package built from main.

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/82aa452b54c2b88e99960f955bc9668c1ccbdc9f/proofs/QubesOS__qubes-core-admin__1021/README.md

</details>

<details><summary>Required assignment of a read-only device, stock vs. with the change</summary>

Stock 4.3.53:

```
$ qvm-block assign --required frontend backend:loop1
$ qvm-start frontend
xvdi ro=0
12 bytes copied, 0.0319356 s, 0.4 kB/s
backing file starts with: GUEST-WROTE
```

With the change:

```
$ qvm-block assign --required frontend backend:loop1
$ qvm-start frontend
      <readonly/>
xvdi ro=1
dd: error writing '/dev/xvdi': Operation not permitted
backing file starts with: RW-ORIGINAL
```

</details>
