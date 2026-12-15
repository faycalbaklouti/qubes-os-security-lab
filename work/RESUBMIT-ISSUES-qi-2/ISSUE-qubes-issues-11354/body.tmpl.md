### Qubes OS release

R4.3 (`xen-hypervisor-4.19.6-7.fc41`)

### Brief summary

Xen returns an error when it runs out of domain IDs, but the next request to create a domain hangs. Xen still holds a lock that such requests need, so I expect every later start or shutdown of a qube to hang until a reboot. R4.3 never reuses a domain ID, and every qube start, disposable and stub domain takes one, so the 32,752nd creation since boot is the one that fails.

### Steps to reproduce

Use a throwaway QEMU guest, because the hypervisor is stuck afterwards. The [proof folder](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/dea665bf92126e1ef60cc28555806bb69fbb4b59/proofs/QubesOS__qubes-issues__11354) has the test program and its scripts.

1. Unpack `/boot/xen-4.19.6.gz` from `xen-hypervisor-4.19.6-7.fc41`.
2. Build an initramfs with busybox, the Xen privcmd module, the compiled test program, and `probe/init` as `/init`. Put it and a Linux kernel where `probe/nested-run.sh` expects them.
3. Run `probe/nested-run.sh xen-4.19.6 exhaust run.log`.

The program creates a domain and destroys it, and repeats that until Xen refuses to create another one with `-ENOMEM`. Then it makes one more creation request.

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

QubesOS/qubes-vmm-xen#226 fixes this and explains the cause. It tests this run again with a patched hypervisor. It also tests the second trigger below on a Qubes OS 4.3.2 dom0 that runs in a VM, with rebuilt packages.

With an explicit domain ID, a creation request fails with `-EINVAL` and leaves the lock held in the same way ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dea665bf92126e1ef60cc28555806bb69fbb4b59/proofs/QubesOS__qubes-issues__11354/logs/before-shipped-4.19.6-7-explicit.log)).

From reading the code, I don't think `qubes-vmm-xen` `main` (Xen 4.22) is affected. Xen releases the lock there when the ID allocation fails.

I produced neither trigger through `libxl` or `qubesd`: the test program made the calls itself.

<details><summary>Trace: shipped hypervisor in QEMU, domain IDs used up, then one more creation request</summary>

Excerpt of the log linked below: the lines that identify the hypervisor, then the output of the test program.

```text
{{FOLD}}
```

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dea665bf92126e1ef60cc28555806bb69fbb4b59/proofs/QubesOS__qubes-issues__11354/logs/before-shipped-4.19.6-7-exhaust.log

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Fable 5.2.

Written with AI assistance.
