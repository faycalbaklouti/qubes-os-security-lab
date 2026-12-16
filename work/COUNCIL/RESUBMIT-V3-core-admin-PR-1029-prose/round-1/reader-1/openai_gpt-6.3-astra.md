1. This prevents a running HVM from appearing to switch networks or disconnect while its emulated network card still uses the old net qube. It’s a temporary restriction until the toolstack can move that interface too.

2. Users of HVMs without a Xen PV network driver, including some Windows installations, can unknowingly leave a qube connected to its old network. The management tools report the requested change as successful even when traffic bypasses the intended VPN or Tor route, or continues after disconnection.

3. qubesd refuses the change if the stubdomain still has a network interface and tells the user to shut down the qube first. It checks all affected qubes before changing or resetting `default_netvm`. HVMs whose PV drivers have unplugged the emulated card can still switch networks while running.

4. The stubdomain’s interface identifies which qubes still use emulated networking. Checking `virt_mode` alone would unnecessarily block HVMs that can already switch safely. Refusing the change avoids reporting a network configuration the toolstack cannot enforce.

5. I’d check that a refused change leaves both the stored preference and the actual network connections untouched, especially when several qubes inherit `default_netvm`. I’d also check what happens if the stubdomain interface disappears during the check, and ask for a live test of the paused HVM case.

6. I would have skimmed or skipped these sentences:

   > The issue's Linux reproducer showed this on Qubes OS 4.3.2.

   > After `qvm-prefs <hvm> netvm <other>` exited 0, 19 of its packets in 20 s still arrived in the old net qube and none in the new one.

   > This is the stopgap andrewdavidwong suggested in https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3746907171.

   > The check looks at the stubdomain's interface and not at `virt_mode`, because "checking for HVM virt_mode is not enough reason" (ben-grande, https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3755129181).

   > The interface identifies affected qubes.

   > The first commit fixes the bug; the second adds one test per existing test class.

7. Yes. The visible text establishes the original failure. I’d open the fold to see whether the patched system actually refuses the change without disturbing existing connections, and whether live switching still works with PV drivers.
