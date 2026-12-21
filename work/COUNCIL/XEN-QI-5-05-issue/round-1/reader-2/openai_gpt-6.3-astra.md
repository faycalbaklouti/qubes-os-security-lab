1. A compromised stub domain can crash the Xen hypervisor. This requires its qube to have an MSI-only PCI device.

2. Xen can crash for users running qubes with MSI-only PCI devices if the corresponding stub domain is compromised.

3. Not stated.

4. Not stated.

5. Does this reproduce on a supported Qubes release with physical hardware? How common is the affected configuration, and what justifies the low priority for a hypervisor crash?

6. None.

7. Yes. I'd want to see evidence of the Xen crash and the device configuration required to trigger it. No such section is visible here.
