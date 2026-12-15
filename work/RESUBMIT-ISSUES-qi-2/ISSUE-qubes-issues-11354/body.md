### Qubes OS release

R4.3 (`xen-hypervisor-4.19.6-7.fc41`)

### Brief summary

After Xen runs out of domain IDs, the next request to create a domain hangs instead of failing. Xen returns `-ENOMEM` to the request that finds no free ID, but it doesn't release the lock that creating and destroying domains need. I expect this to block qube starts and shutdowns until a reboot. R4.3 doesn't reuse domain IDs, so the 32,752nd attempt to create a domain since boot fails. Disposables and stub domains count too.

### Steps to reproduce

The [proof folder](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/dea665bf92126e1ef60cc28555806bb69fbb4b59/proofs/QubesOS__qubes-issues__11354) has the test program and its scripts. `probe/nested-run.sh` boots the hypervisor under test with a minimal dom0 in a QEMU guest on a KVM host, and the guest powers off when the test ends. Don't run the test program on a real Xen system, because it leaves the lock held.

1. Take `/boot/xen-4.19.6.gz` from the `xen-hypervisor-4.19.6-7.fc41` package and decompress it.
2. Save a Linux kernel that boots as a Xen PV dom0 as `probe/nested/vmlinuz`.
3. Build an initramfs with these files and save it as `probe/nested/initramfs.cpio.gz`:
   - `/bin/busybox`
   - `/xen-privcmd.ko`, the Xen privcmd module of that kernel
   - `/domctl-probe`, a static build of `probe/domctl-probe.c`
   - `/init`, a copy of `probe/init`
4. Run `probe/nested-run.sh xen-4.19.6 exhaust run.log`.

To build the test program, link `probe/xenpub` to `xen/include/public` of the Xen 4.19 source. The program repeatedly creates and destroys a domain until Xen returns `-ENOMEM`. Then it asks Xen to create another domain.

### Expected behavior

The next creation request returns `-ENOMEM` again.

### Actual behavior

The next creation request didn't return within 20 s:

```text
(XEN) domctl: out of available domid values, reboot the system
[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (11s)
[probe] after domid exhaustion: lock-free XEN_DOMCTL_getdomaininfo(0) -> 0
[probe] after domid exhaustion: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
```

### Additional information

QubesOS/qubes-vmm-xen#226 fixes this and explains the cause. With the fix, the next request returned `-ENOMEM` in the same QEMU test.

With an explicit domain ID, Xen rejects the request with `-EINVAL` and also keeps the lock ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dea665bf92126e1ef60cc28555806bb69fbb4b59/proofs/QubesOS__qubes-issues__11354/logs/before-shipped-4.19.6-7-explicit.log)). I also tested this case on Qubes OS 4.3.2 in a virtual machine, with packages built from `release4.3` ([record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f6a22c2fc92eb240113d6f393cae928f98a0f1ad/proofs/QubesOS__qubes-vmm-xen__226/README.md)). The next request to create a domain didn't return within 90 s. With the fix, a test qube started and shut down afterwards.

From reading the code, I don't think `qubes-vmm-xen` `main` (Xen 4.22) is affected. Xen releases the lock there when the ID allocation fails.

The test programs called Xen directly. I didn't test either trigger through `libxl` or `qubesd`.

<details><summary>Trace: shipped hypervisor in QEMU, domain IDs used up, then one more creation request</summary>

Excerpt of the log linked below: the lines that identify the hypervisor, then the output of the test program.

```text
(XEN) Xen version 4.19.6 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Fri Dec  4 04:44:15 UTC 2026
(XEN) Latest ChangeSet: 
(XEN) build-id: 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733
[...]
[init] Xen 4.19.6 dom0 up, probe mode: exhaust
[probe] baseline XEN_DOMCTL_getdomaininfo(0) -> 0
[probe] created+destroyed 4096 domains (last d4096, 2s)
[probe] created+destroyed 8192 domains (last d8192, 2s)
[probe] created+destroyed 12288 domains (last d12288, 4s)
[probe] created+destroyed 16384 domains (last d16384, 5s)
[probe] created+destroyed 20480 domains (last d20480, 6s)
[probe] created+destroyed 24576 domains (last d24576, 7s)
[probe] created+destroyed 28672 domains (last d28672, 8s)
(XEN) domctl: out of available domid values, reboot the system
[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (11s)
[probe] after domid exhaustion: lock-free XEN_DOMCTL_getdomaininfo(0) -> 0
[probe] after domid exhaustion: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
[init] probe finished
```

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dea665bf92126e1ef60cc28555806bb69fbb4b59/proofs/QubesOS__qubes-issues__11354/logs/before-shipped-4.19.6-7-exhaust.log

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
