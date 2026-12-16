1. Changing or disconnecting a running HVM's net qube leaves its emulated network card connected to the old network. This patch makes libxl update the stubdomain's network interface alongside the guest's. A companion change to the Linux stubdomain image is needed to restore connectivity on the new network.

2. Users of HVMS with emulated networking, especially Windows guests without the Qubes Windows Tools network driver, can still send traffic through the old net qube even though Qube Manager and `qvm-prefs` show the new setting. This defeats a disconnect or a switch to Whonix or a VPN until the guest restarts.

3. On removal, libxl removes the stubdomain's matching vif first. On addition, it replaces any stale vif at the same device ID and copies the new NIC to the stubdomain. If that fails, it attempts to undo the additions and reports the error.

4. Libxl already creates the stubdomain's vif at startup, but its hot-plug path only updates the guest's vif. The change follows the existing PCI hot-plug sequence for handling both domains.

5. I'd check whether `nic_add_undo()` removes only interfaces created by the failed operation, what happens if cleanup itself fails, and whether a failed switch leaves the displayed network setting accurate. I'd also want the actual companion PR link in place of `STUBDOM_PR_URL`, an upgrade plan for older stubdomain images, and confirmation of the untested MiniOS behavior.

6. I would have skimmed these sentences:

   > Users reported it in QubesOS/qubes-issues#6829.

   > marmarek asked for this fix on QubesOS/qubes-core-admin#1029.

   > 0631 is in the upstreamable 600 band and applies cleanly to Xen 4.22.0 and master.

   > Written with AI assistance: Claude Fable 5.1 wrote the patch and the test scripts, Claude Fable 5.1 and Claude Opus 5.5 wrote this text, GPT 6.3 Astra reviewed the patch and trimmed the text, the packages were built and tested by the scripts on a bare-metal Qubes OS 4.3.2 host, and nothing was checked by hand.

7. Yes. The trace summaries tell me where the interfaces ended up. I'd open the section to see whether the tests also verified actual traffic, covered the failure and rollback paths, and exercised this patch with the old stubdomain image.
