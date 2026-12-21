### Qubes OS release

R4.3, tested on the shipped `xen-hypervisor-4.19.6-7.fc41`. Current 4.19.6-9.fc41 is also affected. R4.4 development (xen 4.22.0-1) is affected according to the source.

### Brief summary

A compromised QEMU in an HVM qube's stub domain can crash Xen and the host with one interrupt bind. QEMU binds the MSI interrupts of the qube's PCI devices through a call that Xen allows a device model to make. In that call, QEMU can pass an MSI-X table address for an MSI-only device. Two things must be true first: QEMU is already compromised, and the qube has an MSI-only device plus at least one MSI-X device. I didn't check how common this combination is on real hardware. On Qubes OS 4.3.2 running under KVM with emulated Intel VT-d, I assigned an emulated MSI-only AHCI controller to the default `sys-net`, next to its network card. A test program in its stub domain made the bind, and the shipped hypervisor crashed with `FATAL PAGE FAULT` in `msixtbl_pt_register` at address 0. No security impact demonstrated.

### Steps to reproduce

Proof page, bug 05: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__pt-irq-msi-type-checks/README.md

The proof runs `shipped-hypervisor/scripts/dm-install.sh`, `dm-run.sh` (`05`), `dmcmd.sh` and `restore-stubdom.sh`, with the probe `dmprobe`. The bind crashes an affected host, so run it on a test system only.

### Expected behavior

Xen rejects the bind with `-EINVAL`, and the host stays up.

### Actual behavior

Xen dereferences the device's missing MSI-X state, and the host crashes.

### Additional information

Cause: `msixtbl_pt_register()` in `xen/arch/x86/hvm/vmsi.c` passes the device to a helper. That helper, `add_msixtbl_entry()`, reads `pdev->msix->nr_entries` without checking that the device has an MSI-X capability. A rebuild with the check returned `-EINVAL` and stayed up. An unmodified rebuild crashed like the shipped build.

No upstream fix or XSA. The unchecked read is still in xen.git staging 4d908c5ec8, stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.

I haven't reported this to the Xen Project. The Xen contributor guide (`AGENTS.md` section 5.1) treats defects that need the privileges of a device model or stub domain over its target as ordinary bugs to fix in public.

No workaround known.

<details><summary>Observed trace (decisive lines; full logs on the proof page)</summary>

Shipped `xen-hypervisor-4.19.6-7.fc41`:

```
stub domain d2: map type=0 bus=0 devfn=0x90 rc=0 pirq=48 entry_nr=1
(XEN) RIP:    e008:[<ffff82d0402c9546>] msixtbl_pt_register+0x146/0x1c0
(XEN) Panic on CPU 0:
(XEN) FATAL PAGE FAULT
(XEN) Faulting linear address: 0000000000000000
```

Rebuild with the check:

```
stub domain d4: bindmsi pirq=48 gflags=0 gtable=0xf0000000 rc=-22
(XEN) pt_irq_create_bind failed (-22) for d3
```

</details>

Written with AI assistance: AI agents read the Xen source, ran the tests and searched xen.git and qubes-issues, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra and Gemini 4 Neon reviewed it.
