# Xen MSI-X passthrough: table access can race with freeing of an MSI descriptor

Status: open in Xen 4.17 to 4.22 and staging. RFC patch prepared, not sent.
The patch has not been run.

## What breaks

When an HVM guest reads or writes the MSI-X table of a passed-through device,
Xen walks the device's list of MSI descriptors holding only an RCU read lock.
When the device model unmaps an interrupt, Xen removes the descriptor from
that list and frees it straight away, under different locks. A walk that is
standing on that descriptor then follows a poisoned pointer or reads freed
memory. In the hypervisor that is a crash, or a mask write on the wrong
interrupt.

## Who can trigger it

An HVM guest with at least two vCPUs and a passed-through device that uses two
or more MSI-X vectors (in Qubes OS: sys-net or sys-usb style qubes in HVM
mode). One vCPU clears MSI-X enable, which makes QEMU unmap the vectors one by
one; another vCPU accesses the table.

## Evidence tier: source reading and build only. Nothing was run.

Path on staging: `xen/arch/x86/hvm/vmsi.c:203-223` (walk), `:329-398` and
`:400-489` (callers), `xen/arch/x86/msi.c:545-567` (`list_del()` then
`xfree()`), `xen/arch/x86/irq.c:2399-2512`. The race was not hit. We have no
host with an MSI-X passthrough device we may crash, and the nested lab cannot
do it.

## How to verify

Read `msixtbl_addr_to_desc()` and `msi_free_irq()` and compare the locks:
the walker holds `msixtbl_rcu_lock`, the free path holds the pcidevs lock and
the domain event lock, and the descriptor is not freed through RCU.

## Fix

`kits/04-msix-desc-rcu/`: RCU list operations and `call_rcu()` for the
descriptor, and a descriptor comparison under the IRQ lock instead of an
`ASSERT()`. It builds in debug and release configurations. It was not boot
tested, which the patch says. First published here on 5 December 2026
(`patches/verified/post-saturation/p1-xen-419/0013-*.patch`); the kit is a
rebase with one unrelated hunk dropped.

Guest-reachable with supported PCI passthrough, so the kit carries
security@xenproject.org in Cc.
