1. This fixes live net qube changes for HVMs that use an emulated network card. The stubdomain needs to connect the emulated card to the new net qube when Xen adds a replacement network interface.

2. An HVM without a Xen PV network driver can keep sending traffic through the old net qube even though `qvm-prefs` shows the new one. This commonly affects Windows guests without the Qubes Windows Tools network driver. Users who switch to a more restrictive net qube may mistakenly believe its restrictions apply.

3. The change enables `mdev` in both stubdomain images and shares the network setup script between boot and hotplug. It bridges the new `nic0` interface when the emulated card is in use and drops it when the guest uses a PV driver or started without a net qube. A companion libxl patch supplies the new interface.

4. The existing bridge setup runs only at boot. Reusing it on hotplug handles later interfaces without adding dependencies. Dropping an unused interface prevents the net qube from routing traffic through the stubdomain instead of the guest's own interface.

5. I'd want the actual companion PR link in place of `VMMXEN_PR_URL`. I'd check repeated switches, disconnecting and reconnecting, and what happens when an HVM without a PV driver starts offline and gets its first net qube later. I'd also ask how the upgrade will communicate the need to restart running HVMs.

6. I would have skimmed these sentences:

   > On a bare-metal Qubes OS 4.3.2 host the issue's Linux reproducer showed 20 packets in 20 s still arriving in the old net qube after the change; with the libxl patch and this change they arrive in the new one and none in the old, and the guest reaches the new net qube.

   > Boot and hotplug share one script that handles only the vif of `nic0` and uses only existing BusyBox applets.

7. Yes. I'd want to see how the tests distinguish traffic reaching the new net qube from traffic simply stopping, and whether they cover both stubdomain images and guests with PV drivers.
