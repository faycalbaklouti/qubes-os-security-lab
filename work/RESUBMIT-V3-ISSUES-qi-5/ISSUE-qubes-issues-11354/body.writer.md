### Qubes OS release

R4.3 (xen-hypervisor-4.19.6-7.fc41, and earlier R4.3 builds that carry patch 1011)

### Brief summary

On R4.3, Xen can refuse to create a domain in two specific ways. After either one, every later toolstack call that needs the Xen domctl lock never returns. Creating and destroying domains both need that lock, so no qube can be started or stopped until reboot.

The first way is the 32,752nd domain creation since boot. Patch `1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch` allocates domain IDs sequentially and never reuses them. Every qube start, disposable and stubdomain uses one ID. The second way is a toolstack request with an explicit domain ID.

### Steps to reproduce

Use a test system, not one you use.

1. On a system running xen-hypervisor-4.19.6-7.fc41, build `domctl-probe.c` from the proof page against the Xen 4.19.6 public headers. Its `xenpub` include directory points to `xen/include/public`.
2. In dom0, as root, run `./domctl-probe explicit`. It asks Xen to create a domain with explicit ID 5, then sends a domctl that takes the lock.
3. Reboot, then run `./domctl-probe exhaust`. It creates and destroys domains until the IDs run out, then sends the same domctl.

### Expected behavior

The failing create returns its error (-EINVAL for the explicit ID, -ENOMEM when IDs run out), and later domctls still work.

### Actual behavior

The error is returned, but the next domctl that takes the lock doesn't return within 20 s, while getdomaininfo (no lock) still works.

### Additional information

- Workaround: none. A reboot clears it.
- Cause: in patch 1011 in qubes-vmm-xen release4.3, the three error paths in `XEN_DOMCTL_createdomain` use `return` while `domctl_lock` is held. They should use `break`, which reaches the unlock.
- main (Xen 4.22) is not affected. The logic moved to `domid_alloc()`, and its failure is handled with `break`.
- Fix: QubesOS/qubes-vmm-xen#226. It changes only the 1011 patch file.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7f9fa27d24f6b8d93aceab3694f6a41be06e14ad/proofs/QubesOS__qubes-issues__11354/README.md

I ran both cases on the shipped `/boot/xen-4.19.6.gz` and on a source build of release4.3. Each ran in a throwaway QEMU/KVM guest with a minimal Linux dom0. With the PR's patch, both cases return the error and the next locked domctl completes. I also installed RPMs built from the PR in a Qubes OS 4.3.2 dom0 and ran the explicit-ID case there. A qube still started and ran afterwards.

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

Written with AI assistance: AI models found the bug, wrote the fix in QubesOS/qubes-vmm-xen#226, ran the tests and wrote this text; no person re-ran them by hand.
