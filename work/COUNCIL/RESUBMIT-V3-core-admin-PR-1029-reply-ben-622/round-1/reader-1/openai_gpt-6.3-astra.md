1. The reply explains which running qubes can change their NetVM. Only an HVM still using its emulated network card is blocked.

2. Not stated. The reply identifies the affected HVMs but doesn't say what goes wrong if they switch NetVMs today.

3. The change checks the stubdomain's `device/vif` entries in Xenstore and rejects the switch before recording the original NetVM or detaching the network.

4. The interface disappears when the PV driver unplugs the emulated card. Checking for its presence avoids blocking HVMs that have switched to PV networking. Checking early avoids changing state on refusal.

5. I'd check whether a switch during boot can race with `DEVICE_DELETED`, and whether a failed Xenstore read is distinguishable from an empty `device/vif` directory. I'd also verify that a refused switch leaves the original network connection intact.

6. “PV network drivers unplug the emulated card at boot.”

7. No. There's no “Testing and verification” section in the rendered reply. The inline test result already answers which qubes could switch NetVMs.
