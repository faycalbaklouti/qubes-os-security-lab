# Kit 04: MSI descriptor lifetime (item post-saturation/p1-xen-419/0013)

Status: SEND as public RFC to xen-devel, security@xenproject.org in Cc.
Lowest confidence of the kits; a judge may prefer to hold it until someone can
boot it with a passed-through MSI-X device.

Base: xen.git staging fd1959f8f6f5. Branch `h3/msix`. Rebase of the published
4.19 patch; the unrelated msixtbl_find_entry() hunk was dropped and the irq
read was restyled.
Attacker: x86 HVM guest kernel with >= 2 vCPUs and a passed-through device
with >= 2 MSI-X vectors. The freeing side runs in the device model on the
guest's behalf: QEMU master hw/xen/xen_pt_msi.c:387-402
(xen_pt_msix_disable() loops over all entries) and :195-230
(msi_msix_disable(): unbind, then xc_physdev_unmap_pirq() per entry). Copy of
the file read: `../../logs/qemu-xen_pt_msi.c`. The QEMU version Qubes ships
was not checked.
Effect by reading: list walk over a descriptor that is unlinked with
list_del() and freed at once.
Xen AGENTS.md 5.1: steps 1 to 3 yes (x86 HVM PCI passthrough is
"Supported, with caveats").

Evidence tier: source reading and x86_64 builds (debug, release). Nothing run,
including the patch.

Files: `0001-*.patch`, `recipients.txt`. Notes:
`../../logs/notes-p1-0013-msix.md`.
