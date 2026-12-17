REPLACE "the interrupt that dom0 used" WITH "dom0's interrupt" because the previous clause already establishes that dom0 took the device.
REPLACE "While the old guest held it masked" WITH "While it was masked" because the preceding sentence identifies who masked it.
REPLACE "The old guest also read the mask state of dom0's entries." WITH "The old guest also read dom0's mask bits." because the opening already names the MSI-X mask bits.
REPLACE "The stale entry is state in Xen, not in the device" WITH "The stale entry is in Xen, not the device" because "state" adds nothing here.
REPLACE "and the device was the NEC xHCI that QEMU emulates." WITH "and the device was QEMU's emulated NEC xHCI." because the shorter phrase identifies the same device and emulator.
REPLACE "None of the Qubes patches touches" WITH "No Qubes patch touches" because both exclude every Qubes patch.
