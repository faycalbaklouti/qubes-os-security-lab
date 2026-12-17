qvm-start of a qube with a required PCI device fails when the device is already bound to pciback, because the extension raises instead of checking the driver first. Skip the bind when the device is already attached to pciback.

To reproduce:

    qvm-pci attach --persistent work dom0:00_14.0
    qvm-start work
