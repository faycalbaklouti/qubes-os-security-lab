1. This adds regression tests for switching the net qube of a running HVM. The actual fixes are in libxl and the Linux stubdomain, and both need to land before these tests.

2. Users running an HVM with an emulated network card can switch it to another net qube or disconnect it and still have traffic leave through the old net qube. That can bypass an intended switch to sys-whonix, for example.

3. It adds two networking tests covering the case where Linux unplugs the emulated card at boot and the case where the guest keeps using it. The IPv6 class inherits both tests.

4. Removing the address from the old net qube makes a successful ping evidence that traffic reached the new one. Testing both configurations checks that the stubdomain has a network interface only when the guest needs it.

5. I'd check that both dependencies have landed, that the tests pass for IPv4 and IPv6, and that `test_116` really uses the emulated card throughout. Does either test cover switching to no net qube? Is the Windows address loss a separate issue?

6. I skimmed these sentences:

   > These regression tests check the fix.

   > Untrusted software in an HVM that uses its emulated network card (no Xen PV network driver) controls that qube's traffic.

   > Reproduced on Qubes OS 4.3.2: with stock packages, the emulated-card test fails at the last ping after the switch.

   > Written with AI assistance: Claude Opus 5.5 wrote the tests and this text, GPT 6.3 Astra reviewed the tests and trimmed the text, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host with no check by hand.

7. Yes. I'd want to see which tests failed on stock packages, whether both network configurations passed with the fixes, and whether reverting to stock reproduced the failure.
