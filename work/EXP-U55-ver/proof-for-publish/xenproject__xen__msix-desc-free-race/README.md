# Xen: an HVM guest with a passed-through MSI-X device can crash the host

A guest that owns a passed-through MSI-X device can crash Xen by reading its own MSI-X table while it switches MSI-X off and on. Xen walks the list of MSI-X descriptors of the device to answer the read, without a lock or RCU protection. At the same time the list loses entries as the device model tears the vectors down. The reader then follows a deleted list node and Xen stops with a general protection fault.

## Security grounds

The attacker is the kernel of an HVM guest that has a PCI device with MSI-X passed through, for example a compromised `sys-net` or `sys-usb` in a default Qubes OS install. It needs at least two vCPUs, which is the Qubes default. It needs no stub domain compromise and no unusual hypercall. It only toggles MSI-X on its own device and reads the MSI-X table of that device.

The boundary is guest to hypervisor. The guest crashes Xen, and with it every qube on the machine.

I crashed the host from the real `sys-usb` after 143 seconds and from the real `sys-net` after 15 seconds. Both runs used the shipped Xen binary in a Qubes OS 4.3.2 test system, nested under KVM with emulated Intel VT-d. Nothing beyond the crash was shown. A reader that has just picked up a node pointer could also read the node after it is freed, but I didn't observe that.

Under the Qubes OS threat model this is a denial of service only, which Qubes doesn't count as a security issue. Under Xen's own policy (section 5.1 of its `AGENTS.md`) a host crash caused by an unprivileged guest with a passed-through device is one.

## The decisive lines

From the `sys-usb` run, where domain 1, vCPU 1 is the reading thread. The full block is in `logs/`.

```
(XEN) ----[ Xen-4.19.6  x86_64  debug=n  Not tainted ]----
(XEN) RIP:    e008:[<ffff82d0402c87ad>] vmsi.c#msixtbl_addr_to_desc+0x4d/0x70
(XEN) RFLAGS: 0000000000010286   CONTEXT: hypervisor (d1v1)
(XEN) rax: 01001001001000f0   rbx: 00000000f20130fc   rcx: ffff83046ddff730
(XEN) rdx: 0100100100100100   rsi: 000000000000000f   rdi: ffff83047c93ada0
(XEN)    [<ffff82d0402c9180>] S vmsi.c#msixtbl_range+0x100/0x1c0
(XEN)    [<ffff82d0402be546>] S hvm_mmio_internal+0x36/0x70
(XEN) Panic on CPU 5:
(XEN) GENERAL PROTECTION FAULT
```

`rdx` holds `LIST_POISON1`, the value that a list removal writes into the removed node. `rax` is that value minus the offset of the list member, so Xen was about to read a descriptor through a deleted node. `rbx` is the address the guest read. It is BAR0 at `0xf2010000`, plus the table offset `0x3000`, plus the vector-control word of entry 15. `rsi` is 15, the entry number Xen was looking for.

| Run | Attacker qube (default settings) | Device, vectors | Result |
|---|---|---|---|
| 1 | `sys-usb`, HVM, 2 vCPUs | NEC xHCI, 16 | host crash after 143 s, `CONTEXT: hypervisor (d1v1)` |
| 2 | `sys-net`, HVM, 2 vCPUs | Intel 82574L, 5 | host crash after 15 s, `CONTEXT: hypervisor (d3v1)` |

The times come from a nested test system with kernel samepage merging (KSM) on at the outer host. So they only say that the window is easy to hit there. On real hardware it is probably narrower, since the outer host can't stall Xen in the middle of the walk.

## Where the bug is

Both functions are the same in Xen 4.19.6, 4.22.0 and current `staging` (`e1b61f9f54f7`, 14 Dec 2026).

The writer is `msi_free_irq()` at `xen/arch/x86/msi.c:564-565`. It unlinks the descriptor and frees it at once. The device model reaches it once per vector when the guest clears MSI-X enable. QEMU unbinds the vector with `XEN_DOMCTL_unbind_pt_irq` and then unmaps its pirq, and that unmap ends in `msi_free_irq()`.

The reader is `msixtbl_addr_to_desc()` at `xen/arch/x86/hvm/vmsi.c:216`. It walks the descriptor list with a plain list walk while its callers hold only `msixtbl_rcu_lock`. That RCU lock protects the list of MSI-X table entries of the domain, not the descriptor list of the device. `msixtbl_range()` and `msixtbl_read()` run it for every guest read of the table, as long as one vector is still bound.

## What a fix has to do

The descriptor list must be safe for the lockless MMIO handlers. One way is to add and remove descriptors with the RCU list helpers and walk the list with `list_for_each_entry_rcu()`. The descriptors are then freed only after a grace period. `msixtbl_write()` also needs to stop relying on a debug-only `ASSERT()` after it reads the IRQ number again.

## How to reproduce

The reproducer is `poc/u55v-msix-race.c`. Build it with `gcc -O2 -Wall -Wextra -Werror -static -pthread -o u55v-msix-race u55v-msix-race.c`. In a qube with a passed-through MSI-X device, as root:

```
echo 0000:00:06.0 > /sys/bus/pci/drivers/xhci_hcd/unbind
./u55v-msix-race 0000:00:06.0 900 1
```

The first argument is the address of the device inside the qube, the second a time limit in seconds, and the third the number of reading threads. CPU 0 toggles MSI-X and CPUs 1 to N read. The program prints a progress line every 5 seconds until the host stops. `scripts/run_01.sh` and `scripts/run_04.sh` are the exact scripts of the two runs.

## Environment

| | |
|---|---|
| Xen | `xen-hypervisor-4.19.6-7.fc41`, `rpm -V` clean, banner `Xen version 4.19.6 (mockbuild@[unknown]) ... debug=n Fri Dec  4 04:44:15 UTC 2026` |
| Xen options | Qubes defaults plus `console=vga,com1 com1=115200,8n1 noreboot` to capture the crash |
| dom0 | Qubes OS 4.3.2, `qubes-core-dom0-4.3.53`, Linux 6.18.64-1, `libvirt-daemon-driver-libxl-10.5.0-3` |
| Device model | stub domain, `xen-hvm-stubdom-linux-4.3.4-1` (QEMU 9.0.2) |
| Qubes | `sys-usb` and `sys-net` as installed (HVM, 2 vCPUs), VM kernel 6.18.64-1 |
| Hardware | nested under KVM: QEMU q35 with `intel-iommu,intremap=on,caching-mode=on`, an emulated NEC xHCI and two 82574L NICs passed through by Qubes |

## Files

- `logs/run01-sys-usb.log` and `logs/run04-sys-net.log`: the full run logs, with versions, the output of the reproducer and the Xen crash block.
- `logs/xen-serial-crash-excerpts.txt`: the Xen console lines around both crashes, with the Xen version banner and command line.
- `poc/u55v-msix-race.c`: the reproducer source. The binary that ran has sha256 `351c13a3d56587312225b0e927aa088e137247aee49a8edbba5e60bf60232d63`.
- `scripts/`: the run scripts and the lab boot changes.

Models used: finding by Gemini 4 Neon, verification and reproduction by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
