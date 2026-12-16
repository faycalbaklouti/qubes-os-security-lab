1. The reply proposes a separate PR to handle network changes in a running stubdomain. It also asks Ben whether to report the underlying libxl problem upstream or carry a Xen patch in Qubes.

2. When someone switches a running guest to another net qube, the stubdomain keeps its connection to the old one. The effect on the guest’s network connectivity is not stated.

3. The proposed stubdomain change would bridge a newly added vif and serve the new gateway. It still needs qubesd to pass in the gateway and libxl to mirror NIC changes to the stubdomain.

4. libxl currently gives the stubdomain its vifs only at startup. It already mirrors PCI changes, which provides a precedent for handling NIC changes.

5. Can this PR work independently of the libxl and stubdomain changes? I’d also check that switching net qubes removes the old connection, establishes the new one and updates the gateway without restarting the guest.

6. “I can't send patches to xen-devel.”

7. No. There’s no “Testing and verification” section in the rendered reply. The author says the end-to-end test is still to come.
