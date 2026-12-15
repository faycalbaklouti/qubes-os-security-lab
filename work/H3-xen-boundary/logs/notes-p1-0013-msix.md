# p1/0013 MSI-X table walk vs msi_desc free (staging fd1959f8f6f5)

## Code
- Reader: msixtbl_write() xen/arch/x86/hvm/vmsi.c:400-489 and msixtbl_read()
  :329-398 run on a guest MMIO access to the MSI-X table page of a
  passed-through device. They hold only rcu_read_lock(&msixtbl_rcu_lock)
  (:414, :341). msixtbl_write() calls msixtbl_addr_to_desc() (:466), which
  walks entry->pdev->msi_list with plain list_for_each_entry() (:217-220).
- Writer: unmap_domain_pirq() xen/arch/x86/irq.c:2399-2512 ends in
  msi_free_irq() (:2508), xen/arch/x86/msi.c:545-567: list_del(&entry->list)
  (:564, sets next = LIST_POISON1, xen/include/xen/list.h:181-187) then
  xfree(entry) (:565). It holds the pcidevs read lock and d->event_lock
  (irq.c:2412-2413). The reader takes neither.
- msi_desc is not freed through RCU, so the reader's RCU section does not
  keep it alive.
- Second point of the patch: msixtbl_write() reads msi_desc->irq (:467, :470)
  outside desc->lock and then only has ASSERT(msi_desc == desc->msi_desc)
  (:479).

## Who drives each side
- Reader: any vCPU of an HVM guest that has an MSI-X capable device passed
  through, by writing the vector control word of a table entry.
- Writer: PHYSDEVOP_unmap_pirq on the guest, xen/arch/x86/physdev.c:140-161,
  xsm_pirq_mapping(XSM_DM_PRIV). That is the device model (QEMU in dom0 or in
  a stub domain). QEMU does it when the guest clears MSI-X enable in the
  emulated config space, one unbind + unmap per vector, so a second vCPU of the
  guest can cause it at will without any privilege.
- So the least privileged party that can cause both sides is an HVM guest with
  >= 2 vCPUs and a passed-through MSI-X device. SUPPORT.md: x86 PCI passthrough
  is security supported for HVM with caveats; needs checking against the
  exact wording before sending.

## Guards looked for
- No pcidevs lock, event_lock or per-pdev lock in msixtbl_read/write or their
  callers (hvm_mmio_internal dispatch).
- msixtbl_pt_unregister() removes the msixtbl_entry with RCU only when the last
  bound pirq of the device is unbound; while other vectors are still bound the
  entry stays findable and its pdev list is being shrunk one vector at a time.

## What is established
- Interleaving possible by reading. Window = the reader standing on a list
  node while that node is unlinked and freed. Not hit on a booted Xen (the lab
  has no MSI-X passthrough device we may use and must not be crashed).
- Expected effect when hit: reader follows LIST_POISON1 (0x00100100) or freed
  heap memory: page fault in Xen = host crash; in release builds also a mask
  write for a wrong irq_desc if the IRQ number was reused.

## Fix status
- Published patch (RCU list + call_rcu free + desc check) was built for 4.19
  only and "needs minor asm/msi.h rebase on 4.21+". Not rebased or built on
  staging in this lane before the kit below was prepared (see kit status).
