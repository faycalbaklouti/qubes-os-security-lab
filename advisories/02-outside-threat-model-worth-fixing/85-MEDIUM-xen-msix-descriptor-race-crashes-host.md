# Xen: a compromised sys-net or sys-usb can crash the whole machine through an MSI-X table race

Security grounds: an attacker with root in an HVM qube that holds a PCI device with MSI-X can crash Xen, and with it every qube on the machine. The race uses two vCPUs, the default for both `sys-net` and `sys-usb`. One vCPU reads the MSI-X table of the device while another turns MSI-X off and on. Xen walks the list of MSI descriptors of the device without a lock while the device model tears the vectors down, and it follows a node that was already unlinked. Both default qubes crashed the host on the shipped Qubes OS 4.3.2 hypervisor.

Qubes OS excludes denial of service from its threat model, so this gets no Qubes OS issue. Xen treats a guest crashing the host as a security issue. Only the crash was shown, not a read or write of freed memory.

No Xen release has a fix, and no workaround was tested ([Workaround](#workaround)). Test builds with a [prototype fix](#fix-state) didn't crash.

| | |
|---|---|
| **Classification** | Folder `02`, MEDIUM. Xen: `sec:mid`, an unprivileged guest crashes the host. Qubes OS: `bug:mid`, a denial of service, which is below the QSB bar. |
| **Affected version** | Qubes OS 4.3.2 with `xen-hypervisor-4.19.6-7.fc41`, tested. Xen 4.22.0 and upstream `staging` at `e1b61f9f54f7` (14 December 2026) have the same code, by source reading. |
| **How it was proven** | Live on a Qubes OS 4.3.2 test system nested under KVM with emulated VT-d: the shipped hypervisor crashed from both default qubes. Xen built from source crashed the same way in debug and release builds. Bare metal wasn't tested. |
| **Verified fix** | None released. In test builds, a change that frees descriptors only after an RCU grace period ran without a crash. |
| **Upstream** | Bug report without a patch, sent to the Xen security team on 17 December 2026. No reply yet. |

See the [proof][proof], the [runs on Xen built from source][src] and the [audit notes][notes].

## Impact

A general protection fault stops Xen and all qubes, losing unsaved work.

Qubes OS assumes the default `sys-net` and `sys-usb` can be compromised because they handle untrusted network traffic and USB devices. The reproducer needs no stub domain compromise and no raw hypercalls. It unbinds the driver of the device in the qube, turns MSI-X Enable on and off from one thread and reads the table from another.

| Run | Qube (defaults) | Device, vectors | Harness time (`wall_sec`) |
|---|---|---|---|
| 1 | `sys-usb`, HVM, 2 vCPUs | NEC xHCI, 16 | 143 s |
| 2 | `sys-net`, HVM, 2 vCPUs | Intel 82574L, 5 | 15 s |

Both runs show the same Xen fault (run 1 below):

```text
(XEN) RIP:    e008:[<ffff82d0402c87ad>] vmsi.c#msixtbl_addr_to_desc+0x4d/0x70
(XEN) RFLAGS: 0000000000010286   CONTEXT: hypervisor (d1v1)
(XEN) rdx: 0100100100100100   rsi: 000000000000000f   rdi: ffff83047c93ada0
(XEN)    [<ffff82d0402c9180>] S vmsi.c#msixtbl_range+0x100/0x1c0
(XEN) Panic on CPU 5:
(XEN) GENERAL PROTECTION FAULT
```

`rdx` holds the poison value that `list_del()` writes into a node it unlinks, and the context is vCPU 1 of the qube. The outer KVM host emulated both devices with KSM on. The times show only that the race was easy to hit there.

## Am I affected?

In dom0:

```sh
rpm -q xen-hypervisor
qvm-pci
qvm-prefs sys-net virt_mode
qvm-prefs sys-net vcpus
```

On Qubes OS 4.3.2, `xen-hypervisor-4.19.6-7.fc41.x86_64` is affected. `qvm-pci` lists devices and their qubes. Repeat the two `qvm-prefs` commands for each such qube: `hvm` and two or more vCPUs mean that the qube can run the race. To see whether a device has MSI-X, run the command below with its address from that list. For example, `dom0:00_14.0` in the list is `00:14.0` here:

```sh
sudo lspci -vv -s 00:14.0 | grep MSI-X
```

`MSI-X: Enable` indicates MSI-X support.

## Workaround

No workaround was tested. A qube with one vCPU probably can't race itself, because its only vCPU waits while the device model handles the write that turns MSI-X off. That would also make the qube slower.

## Verify the fix

When a fixed Xen package is released, `rpm -q xen-hypervisor` in dom0 shows whether it is installed. The reproducer in the [proof folder][proof] crashes an affected host, so run it only on a test system.

## Fix state

The test build in the [proof folder][proof] unlinks descriptors with `list_del_rcu()`, frees them after an RCU grace period and walks the list with `list_for_each_entry_rcu()`. With it, a 1,200-second run didn't crash. The prototype fix of the [source builds][src] also makes `msixtbl_write()` check that the IRQ still belongs to the descriptor, and two 180-second runs with it didn't crash.

[Advisory 45][a45] listed this race on 5 December 2026 as item `0013`, from source review.

## Technical details

| What happens | Code, the same in Xen 4.19.6, 4.22.0 and `staging` |
|---|---|
| `msi_free_irq()` unlinks the descriptor with `list_del()` and frees it with `xfree()` | `xen/arch/x86/msi.c`, lines 564-565 |
| `msixtbl_addr_to_desc()` walks the descriptor list of the device without a lock that the free path also takes | `xen/arch/x86/hvm/vmsi.c`, line 216 |
| The only lock of the MSI-X table handlers, `msixtbl_rcu_lock`, protects the list of table entries, not the descriptor list | `xen/arch/x86/hvm/vmsi.c` |
| When the guest turns MSI-X off, QEMU 9.0.2 in the stub domain unbinds and unmaps the vectors one at a time. Xen keeps the table entry until the last vector is unbound, so the table handlers still run while descriptors are freed | `xen_pt_msix_disable()` in the stub domain QEMU, `msixtbl_pt_unregister()` in `xen/arch/x86/hvm/vmsi.c` |

## What was not tested

- Real hardware. Both devices were emulated, behind emulated VT-d.
- Any effect beyond the crash, such as a read or write of freed or reused memory.
- A qube with a single vCPU.

[proof]: ../../proofs/xenproject__xen__msix-desc-free-race/README.md
[src]: ../../proofs/xenproject__xen__msix-desc-free-race/source-build-runs/README.md
[notes]: ../../docs/audits/exp-u55-2026-12-15.md
[a45]: 45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md

Models used: first found in an earlier audit (Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2), runs on Xen built from source by Gemini 4 Neon, runs on the shipped hypervisor and the reproducer by Claude Opus 5.5, later runs and test builds in the proof folder by Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
