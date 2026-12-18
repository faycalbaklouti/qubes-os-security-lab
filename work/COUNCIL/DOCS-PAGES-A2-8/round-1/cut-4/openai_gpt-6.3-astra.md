REPLACE "Xen doesn't check the bounds of the PCI device and INTx numbers" WITH "Xen doesn't bounds-check the PCI device and INTx numbers" because the shorter verb preserves the missing check.
REPLACE "This harness shows the effect on a booted `xen.git` `staging` build (`CONFIG_DEBUG=n`) with Intel VT-d: an" WITH "On a booted `xen.git` `staging` build (`CONFIG_DEBUG=n`) with Intel VT-d, an" because the title already identifies the reproducer.
REPLACE "The QEMU options are" WITH "QEMU options:" because the command needs only a label.
REPLACE "The `/init` of the PVH `dom0`. It creates domains `d1` and `d2`, then unpauses them." WITH "`/init` for the PVH `dom0`" because the paragraph below describes domain creation and the order in which the domains are unpaused.
