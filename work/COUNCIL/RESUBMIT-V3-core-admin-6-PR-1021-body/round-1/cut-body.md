At startup, a qube can write to a block device its backend qube offers read-only if assigned with `qvm-block assign --required` without `read-only=yes`. The write reaches the read-only loop device's backing file. 

Dynamic attach applies the device's mode in `pre_attachment_internal()`. Required devices bypass that function: at startup, `xen.xml` renders the libvirt config using only the assignment options.

For required block devices in mode r, `xen.xml` now adds `read-only=yes` to a copy of the assignment options. The check belongs here because qubesd also renders `devices/block.xml` on detach.

 At qube start, such a device is attached read-only even if the assignment says `read-only=no`. Dynamic attach rejects that combination, but refusing to start the qube would be a broader change.

release4.3 has the same bug.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on 14 Dec on Qubes OS 4.3.2 running as a KVM guest, with stock qubes-core-dom0 4.3.53, then the same version rebuilt with the three template lines, then stock again. A frontend qube got a backend qube's loop device, made read-only with `blockdev --setro`, through a required assignment. On stock, before and after, the frontend's write reached the backing file, with or without `-o read-only=no`. With the change, the libvirt config had `<readonly/>`, the write failed with "Operation not permitted", and the file stayed unchanged. Attach and detach of a writable device, `--ro`, a required writable device across a restart, and auto-attach at start behaved the same with both packages. I didn't test real hardware, HVM qubes, or a package built from main.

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

Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.
