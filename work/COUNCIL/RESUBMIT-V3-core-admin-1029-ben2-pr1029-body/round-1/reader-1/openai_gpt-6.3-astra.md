1. This PR adds regression tests for switching a running HVM to a different net qube. The actual fixes are in libxl and the Linux stubdomain, and both need to land first.

2. Users running an HVM with an emulated network card, such as Windows without Qubes Windows Tools, can still send traffic through the old net qube after switching to a VPN, sys-whonix or no net qube at all.

3. It adds two tests. One checks that the stubdomain has no vif when Linux has unplugged the emulated card. The other keeps the emulated card active. Both switch net qubes and check connectivity to an address that only the new net qube can answer. The IPv6 class inherits both tests.

4. Removing the address from the old net qube prevents a successful ping over the old path from passing the test. The two cases cover both ways an HVM can use its network hardware.

5. I'd check that the emulated-card test actually uses the stubdomain's vif, that both tests pass for IPv4 and IPv6 with the fixes installed, and whether switching to no net qube is covered elsewhere. I'd also check whether the Windows driver issue needs separate tracking.

6. I skimmed these sentences:

   > Untrusted software in an HVM that uses its emulated network card (no Xen PV network driver, for example Windows without Qubes Windows Tools) controls that qube's traffic.

   > A Windows qube with the Qubes Windows Tools network driver also lost its address after a switch until `network-setup.exe` ran again, which I asked about in the review thread.

   > Written with AI assistance: Claude Opus 5.5 wrote the tests and this text, GPT 6.3 Astra reviewed the tests and trimmed the text, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host with no check by hand.

7. Yes. I'd want to see that test_116 fails for the expected reason on stock packages, passes with both fixes installed and fails again when the stock packages are restored.
