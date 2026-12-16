1. This reports a PCI device addressing bug in HVM qubes. After a write to a Base Address Register (BAR), the device still responds at its previous address.

2. PCI devices in HVM qubes continue responding at the old address after a BAR write. The user-visible consequences are not stated.

3. Not stated.

4. Not stated.

5. Does the device respond at both addresses or only the old one? Which devices and Qubes releases are affected? What happens to the guest in practice?

6. None. The title is the only text.

7. Yes, if available. I'd want to see the observed behavior before and after the BAR write. No “Testing and verification” section is visible.
