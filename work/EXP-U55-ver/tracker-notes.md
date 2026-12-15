# Tracker notes from EXP-U55-ver (Qubes OS side)

Both findings are Xen bugs. Xen counts them as security issues, so they go to Xen as bug reports (see the judge-queue items). For Qubes OS neither gets an issue or PR. The notes below record where each one stands for Qubes OS.

## EXP-U55-01: MSI-X descriptor freed while the MSI-X table handlers walk it (bug:mid for Qubes OS)

A compromised `sys-net` or `sys-usb` can crash the whole machine by toggling MSI-X on its own passed-through device while another of its vCPUs reads the MSI-X table. This was reproduced on the shipped Qubes OS 4.3.2 hypervisor (`xen-hypervisor-4.19.6-7.fc41`) from the default `sys-usb` and the default `sys-net`. Qubes OS doesn't count a denial of service as a security issue, so there is no QSB-style item and no qubes-issues issue. The fix has to come from Xen, and Qubes OS will get it with a Xen update. A single-vCPU `sys-net` or `sys-usb` probably can't race itself, because its only vCPU waits while the device model handles the config write, but that is untested and is not a recommended workaround.

## EXP-U55-02: stale MSI-X table entry after a forced detach (not reachable with Qubes tools)

After `xl pci-detach -f` from a running HVM guest, the old guest keeps control over the MSI-X mask bits of the device for its next owner. Qubes OS 4.3.2 doesn't reach this with its own tools, because `qvm-pci detach` on a running HVM qube leaves the device in place (EXP-U18). Only a dom0 administrator running `xl pci-detach -f` by hand gets there. No Qubes OS action is needed. If Qubes OS later implements live detach for HVM qubes, the detach must not be forced while the device model still has vectors bound.
