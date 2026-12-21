1. A compromised stub domain can crash the Xen hypervisor. The reported condition is that its qube has an MSI-only PCI device.

2. Xen can crash, affecting the entire host rather than just the qube with the device.

3. Not stated.

4. Not stated.

5. Which Qubes and Xen versions are affected? Has the host crash been reproduced on real hardware? Does the proposed fix preserve normal operation of MSI-only devices?

6. None.

7. Yes. I'd want to see evidence of the host crash and the conditions required to trigger it. No testing section is visible in the supplied title.
