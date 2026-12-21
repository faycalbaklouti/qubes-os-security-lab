### Qubes OS release

R4.3, `xen-hypervisor` 4.19.6-9.fc41 (tested on 4.19.6-7.fc41). R4.4 (development, xen 4.22.0-1) has the same code, but wasn't tested. No qubes-vmm-xen patch touches this code.

### Brief summary

A compromised net or USB qube can crash Xen, stopping the machine and all qubes. The attacker needs root or kernel access in an HVM qube with a passed-through MSI-X device and two vCPUs, such as the default `sys-net` and `sys-usb`, but no stub domain compromise. The shipped hypervisor crashed in all three runs, from `sys-usb` with an NEC xHCI controller and from `sys-net` with an Intel 82574L network card.

No security impact demonstrated: the tests showed only a host crash, and Qubes OS doesn't count denial of service as a security issue.

### Steps to reproduce

Setup, runs and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__msix-desc-free-race/README.md

Its run script is `scripts/run08.sh`, and the earlier runs are in `earlier-runs/scripts/`. The reproducer is `poc/msix-race.c`, run as root in the qube.

### Expected behavior

Xen and the other qubes keep running, whatever a qube does with its own device.

### Actual behavior

Xen crashes with a general protection fault. One register holds the list poison value.

### Additional information

In xen.git, `msixtbl_addr_to_desc()` in `xen/arch/x86/hvm/vmsi.c` walks the device's MSI descriptor list without a lock. At the same time, `msi_free_irq()` in `xen/arch/x86/msi.c` unlinks and frees descriptors from that list without RCU. A test build that walks and frees the list with RCU ran for 1,200 seconds without a crash, and an unmodified rebuild crashed again.

No upstream fix or XSA yet (latest: XSA-552, 15 Dec). Both functions still work this way in xen.git staging at 4d908c5ec8 (18 Dec), and in stable-4.19 at f671f965a5, stable-4.20 at fd2ecf4e2b and stable-4.22 at 59e7e39179. Xen treats host crashes triggered by unprivileged guests as security issues. I reported this bug to security@xenproject.org on 17 Dec, in public from the start. No acknowledgement on record as of 21 Dec.

All runs were in Qubes OS 4.3.2 under KVM with emulated Intel VT-d, not on real hardware.

No workaround known. The [advisory](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/advisories/02-outside-threat-model-worth-fixing/85-MEDIUM-xen-msix-descriptor-race-crashes-host.md) mentions giving the affected qubes one vCPU, which I haven't tested.

Written with AI assistance: AI did the test runs, the test builds and the source check, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it.
