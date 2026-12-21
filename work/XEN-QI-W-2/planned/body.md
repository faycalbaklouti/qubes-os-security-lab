### Qubes OS release

R4.3 with `xen-hypervisor 4.19.6-9.fc41`, and R4.4 development with `xen 4.22.0-1`

### Brief summary

Security grounds: a compromised QEMU in the device-model stub domain of an HVM qube can make Xen free a page that stays mapped read-write in that qube. It needs two calls on its own ioreq server, and Xen allows both to a device model: `XEN_DMOP_get_ioreq_server_info`, then `XENMEM_acquire_resource`. This crosses stub domain isolation, into Xen's page allocator and whichever domain gets the freed page next. The initial QEMU compromise wasn't demonstrated. Every default install has such stub domains (`sys-net-dm` and `sys-usb-dm`).

On upstream Xen staging, the failed acquire call took a page from the HVM guest while GFN `0xfeff0` stayed mapped as RAM. Page reuse wasn't tested on this path. In #11325, the same condition allowed reads and writes to another qube's memory on a live Qubes OS 4.3.2 system.

So once a qube compromises QEMU in its stub domain, it keeps read-write access to a freed page that Xen may give to another domain.

### Steps to reproduce

Proof pages:

- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__ioreq-alloc-pages-free-gfn/README.md
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__kits-2026-12-15/README.md

Tests and scripts:

- `scripts/ioreq_run.sh`
- `scripts/wave1.sh`
- `scripts/wave2.sh`
- `expu19v_set_target`
- the XTF test `test-hvm64-expu19v-ioreq-check`

A test domain stands in for the compromised QEMU: an XTF PV domain that got device-model rights over a paused HVM guest through `XEN_DOMCTL_set_target`.

### Expected behavior

The failed acquire call doesn't free a page still mapped.

### Actual behavior

The guest's page count drops from 32752 to 32751, and GFN `0xfeff0` stays mapped as RAM (`HVMMEM_ram_rw`) in the guest.

### Additional information

The cause is in `ioreq_server_alloc_pages()` in `xen/common/ioreq.c` (lines 467-480 at staging 4d908c5ec8, 18 December). On any error it calls `ioreq_server_free_mfn(s, false)`. That includes the `-EPERM` from `ioreq_server_alloc_mfn()` when the page came from a guest frame. `ioreq_server_free_mfn()` then drops the allocation and type references while `iorp->gfn` stays in the guest's P2M.

The same code is in stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179. Neither qubes-vmm-xen branch carries an ioreq patch (release4.3 at 60777e8, main at 9b0525d). R4.3 evidence comes from source and disassembly of the 4.19.6 build, not a live Qubes OS run.

As of 21 December, there's no upstream fix or XSA for this bug. I reported the bug publicly without a patch on 16 December. The Xen security team acknowledged receipt that day. Xen's contributor guide treats defects that need "the privileges of a device-model or stub domain over its target domain" as ordinary bugs to fix in public (`AGENTS.md` section 5.1 in xen.git staging). So Qubes OS can't count on an XSA for the fix.

Issue #11325 reaches the same condition through a different ioreq path.

No workaround known.

Written with AI assistance: AI ran the tests and checked the R4.3 code, and Claude Opus 5.5 wrote this text, reviewed by GPT 6.3 Astra.
