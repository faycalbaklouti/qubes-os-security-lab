### Qubes OS release

R4.3 (`xen-hypervisor-4.19.6-7.fc41`)

### Brief summary

The Xen toolstack hangs after either of two domain creation failures. Starting a qube hangs until reboot, and so does any other call that needs Xen's domctl lock.

Xen fails on the 32,752nd domain creation since boot or on a request with an explicit ID. Each domain, including a stubdomain, uses one ID.

### Steps to reproduce

Use a test system only.

1. In a qube, put `domctl-probe.c` from the proof page next to the Xen 4.19.6 source (tag `RELEASE-4.19.6`), then build it:
   ```
   ln -s xen/xen/include/public xenpub
   gcc -O2 -Wall -static -o domctl-probe domctl-probe.c
   ```
2. Copy `domctl-probe` to dom0. As root in dom0, run `./domctl-probe explicit`.
3. Reboot, then run `./domctl-probe exhaust`.

### Expected behavior

Domain creation returns `-EINVAL` for an explicit ID or `-ENOMEM` when IDs run out. Later domctls still work.

### Actual behavior

Xen returns the error, but the next locked domctl doesn't return within 20 s. The lock-free `getdomaininfo` still works.

### Additional information

- Cause: release4.3 patch 1011 assigns domain IDs sequentially without reuse. Three error paths leave `domctl_lock` held.
- main (Xen 4.22) is unaffected: the logic moved to `domid_alloc()`, whose failure triggers `break`.
- Fix: QubesOS/qubes-vmm-xen#226 (patch 1011 only).
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-issues__11354/README.md

With the PR's RPMs in Qubes OS 4.3.2 dom0, a qube started and ran after the explicit-ID case. Only the bare hypervisor was tested for exhaustion.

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
