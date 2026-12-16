1. A running HVM that uses an emulated network card can keep sending traffic through its old net qube after the user changes or disables networking. This patch makes libxl update the stubdomain’s network interface alongside the guest’s. Switching networks without restarting also requires a companion change to the Linux stubdomain.

2. Users of HVMs with emulated networking, particularly Windows without the Qubes Windows Tools network driver, see the new setting in Qube Manager and `qvm-prefs` while traffic continues through the old net qube. They can mistakenly believe the qube is offline or that its traffic now goes through Whonix or a VPN.

3. On removal, libxl removes the stubdomain’s matching vif first. On addition, it creates the corresponding stubdomain vif, replacing any stale one at the same device ID. If that addition fails, it removes the newly created interfaces and reports the error.

4. The stubdomain’s vif carries the emulated NIC’s traffic, but libxl currently creates it only at startup. Updating it during hot-plug addresses that mismatch and follows the existing PCI hot-plug sequence.

5. I’d check whether `nic_add_undo()` leaves both domains in a consistent state after a failed add, and whether recovery works on the next attempt. I’d also ask for the actual companion PR link, the intended package rollout order, and confirmation that disconnecting until restart is acceptable for older images and MiniOS. Is the unsigned patch acceptable in the 600 band?

6. I would have skimmed these sentences:

   > The issue's Linux reproducer showed that traffic still reached the old net qube on Qubes OS 4.3.2 after switching net qubes or selecting none.

   > Changing net qubes cuts off an HVM running the old stubdomain image until the qube restarts.

   > A maintainer taking it upstream must sign it off.

7. Yes. The trace summaries describe which vif exists and where it connects. I’d open the testing section to see whether actual traffic reached the intended net qube after switching, stopped after selecting none, and continued working normally with a PV driver.
