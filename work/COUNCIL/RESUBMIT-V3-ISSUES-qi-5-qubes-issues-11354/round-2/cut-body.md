### Qubes OS release

R4.3 (xen-hypervisor-4.19.6-7.fc41)

### Brief summary

After either of two domain creation failures, every later toolstack call that needs Xen's domctl lock hangs. Qubes can't start or stop until reboot.

Xen rejects the 32,752nd domain creation since boot or any creation request with an explicit ID. Patch 1011 assigns IDs sequentially without reuse. Each qube start, disposable and stubdomain uses one ID.

### Steps to reproduce

Use a test system only.

1. Build `domctl-probe.c` from the proof page against the Xen 4.19.6 public headers.
2. As root in dom0, run `./domctl-probe explicit`. It asks Xen to create a domain with explicit ID 5, then sends a domctl that takes the lock.
3. Reboot, then run `./domctl-probe exhaust`. It creates and destroys domains until the IDs run out, then sends the same domctl.

### Expected behavior

Domain creation returns -EINVAL for an explicit ID or -ENOMEM when IDs run out. Later domctls still work.

### Actual behavior

Xen returns the error, but the next locked domctl doesn't return within 20 s. The lock-free getdomaininfo still works.

### Additional information

- Workaround: none. 
- Cause: in qubes-vmm-xen release4.3 patch 1011, three domain-create error paths return without releasing `domctl_lock`.
- main (Xen 4.22) is unaffected: the logic moved to `domid_alloc()`, whose failure triggers `break`.
- Fix: QubesOS/qubes-vmm-xen#226 (patch 1011 only).
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7f9fa27d24f6b8d93aceab3694f6a41be06e14ad/proofs/QubesOS__qubes-issues__11354/README.md

I tested both cases on the shipped `/boot/xen-4.19.6.gz` and a release4.3 source build, each in a throwaway QEMU/KVM guest with a minimal Linux dom0. With the fix, both cases return the error and the next locked domctl completes. In Qubes OS 4.3.2 dom0 with RPMs built from the PR, a qube started and ran after the explicit-ID test.

<details><summary>Decisive lines (shipped hypervisor, xen-hypervisor-4.19.6-7.fc41)</summary>

```
[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> -22
[probe] after explicit-domid create: lock-free XEN_DOMCTL_getdomaininfo(0) -> 0
[probe] after explicit-domid create: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
(XEN) domctl: out of available domid values, reboot the system
[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (11s)
[probe] after domid exhaustion: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
```

</details>

Written with AI assistance: AI models found the bug, wrote the fix, ran the tests and wrote this text, with no step done by hand.
