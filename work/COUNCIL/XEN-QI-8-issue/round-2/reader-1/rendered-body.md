### Qubes OS release

R4.3 (`xen-hypervisor 4.19.6-9.fc41`), and R4.4 in development with Xen 4.22.0-1

### Brief summary

An HVM qube's kernel can race its emulated 8259A PIC from two vCPUs and crash the whole host. The default `sys-net` and `sys-usb` and Windows qubes are two-vCPU HVMs. Tests ran on upstream Xen under KVM. Qubes OS checks were source-only.

No security impact demonstrated: Qubes OS doesn't classify denial of service as a security issue.

### Steps to reproduce

Full commands and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__kits-2026-12-15/README.md

The runs use the script `scripts/vpic_run2.sh` and the XTF test `xke2e-vpic-race2` on release builds of upstream Xen staging.

### Expected behavior

The host keeps running however a qube's kernel uses its emulated PIC.

### Actual behavior

Xen hits `BUG_ON(irq < 0)` in `vpic_intack()` and the host panics:

```
Xen BUG at arch/x86/hvm/vpic.c:169
Panic on CPU 3
```

Staging fd1959f8f6 panicked in 2 of 2 runs, within a minute, and e1b61f9f54 about 20 seconds after the race started.

### Additional information

The PIC poll read, `vpic_ioport_read()`, clears the poll flag without the vPIC lock before it calls `vpic_intack()`, and its caller takes no lock either. A Xen build that tests and clears the poll flag under the vPIC lock survived 1,000,000 iterations of the race.

The same unlocked code is in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179, and no Qubes patch changes it. The Xen security team acknowledged the public report without a patch on 16 Dec. As of 21 Dec, no advisory or fix is public (latest: XSA-552, 15 Dec). Xen treats host crashes triggered by unprivileged guests as security issues, so an XSA is possible.

The test used IRQ4 of an emulated serial port (`serial = "pty"` in the guest's configuration). Other interrupt sources weren't tested. That port is unconfirmed on Qubes HVMs.

No workaround known.

Written with AI assistance: AI agents ran the tests on the proof page and checked the Xen source, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it.
