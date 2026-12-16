Form of the text (an edit of our own open issue on QubesOS/qubes-issues, filed with the Bug report (Markdown template); kind bug, priority mid):
- Exactly these six headings, in this order, and no others: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information.
- Expected and Actual are one line each (Actual may add the decisive lines in a code block).
- Additional information points (workaround, cause permalink, fix PR, proof link, related items); it doesn't narrate. One <details><summary>...</summary> fold at its end with the decisive observed lines given below, verbatim. Full logs stay on the proof page.
- The last line of the body is exactly: Written with AI assistance: AI models found the bug, wrote the fix in QubesOS/qubes-vmm-xen#226, ran the tests and wrote this text; no person re-ran them by hand.
- No model names in the body. No @mentions. Don't call anything by internal names (no lab or host names).
- This is a bug (a hang), not a security claim: write no security-grounds paragraph.
- Our fix PR QubesOS/qubes-vmm-xen#226 is open and carries the explanation, so the issue stays short and points to it.

Facts:
- What the user sees: on R4.3, after Xen refuses to create a domain in two specific ways, every later toolstack call that needs the Xen domctl lock (creating or destroying a domain, so starting or stopping qubes) never returns, until reboot.
- When: (a) the 32,752nd domain creation since boot, because the R4.3 patch allocates domain IDs sequentially and never reuses them (every qube start, disposable and stubdomain uses one); (b) a toolstack request with an explicit domain ID.
- Cause: Qubes patch 1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch in qubes-vmm-xen release4.3: its three error paths in XEN_DOMCTL_createdomain `return` while domctl_lock is held, instead of `break`, which would reach the unlock.
- main (Xen 4.22) is not affected: the logic moved to domid_alloc() and its failure is handled with break.
- Steps (need a test system, not one you use): 1. On a system running the R4.3 hypervisor (xen-hypervisor-4.19.6-7.fc41), build `domctl-probe.c` from the proof page against the Xen 4.19.6 public headers (its `xenpub` include directory points to `xen/include/public`). 2. In dom0, as root, run `./domctl-probe explicit`: it asks Xen to create a domain with explicit ID 5, then sends a domctl that takes the lock. 3. `./domctl-probe exhaust` does the same after creating and destroying domains until the IDs run out.
- Expected: the failing create returns its error (-EINVAL for the explicit ID; -ENOMEM and the Xen message `domctl: out of available domid values, reboot the system` when IDs run out), and later domctls still work.
- Actual (observed): the error is returned, then the next domctl that takes the lock doesn't return within 20 s. A domctl without the lock (getdomaininfo) still works.
- Where observed: the shipped hypervisor /boot/xen-4.19.6.gz from xen-hypervisor-4.19.6-7.fc41 and a source build of the same release4.3 tree, each booted in a throwaway QEMU/KVM guest with a minimal Linux dom0 running the probe; with the PR's patch both cases return the error and the next locked domctl completes. A second record booted RPMs built from release4.3 and from the PR in a Qubes OS 4.3.2 dom0 (explicit-ID case): with the PR, a qube still started and ran afterwards. Both are linked from the proof page.
- Workaround: none; reboot clears it.
- Affected releases: R4.3 (xen 4.19.6-7 and earlier R4.3 builds with patch 1011).
- Fix: QubesOS/qubes-vmm-xen#226 (open), changes only the 1011 patch file.
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7f9fa27d24f6b8d93aceab3694f6a41be06e14ad/proofs/QubesOS__qubes-issues__11354/README.md
- Decisive lines for the fold (verbatim, shipped hypervisor xen-hypervisor-4.19.6-7.fc41):
```
[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> -22
[probe] after explicit-domid create: lock-free XEN_DOMCTL_getdomaininfo(0) -> 0
[probe] after explicit-domid create: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
(XEN) domctl: out of available domid values, reboot the system
[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (11s)
[probe] after domid exhaustion: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
```
