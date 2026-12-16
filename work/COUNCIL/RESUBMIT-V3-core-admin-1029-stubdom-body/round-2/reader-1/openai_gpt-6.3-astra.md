1. This fixes live net qube switching for HVMs that use an emulated network card. The stubdomain needs to connect the replacement network interface to its bridge so traffic follows the user's choice.

2. Traffic continues through the old net qube even though `qvm-prefs` shows the new one. This affects HVMs without a Xen PV network driver, commonly Windows guests without the Qubes Windows Tools network driver.

3. An `mdev` rule runs the same bridge setup at boot and when a new vif appears. It drops the new vif if the guest unplugged the emulated NIC or started without a net qube. A separate libxl change supplies the replacement vif.

4. The existing bridge setup runs only at boot. Reusing it on hotplug handles later switches, while dropping unnecessary vifs prevents the net qube from preferring the stubdomain's route over the guest's own route.

5. I'd check how the handler distinguishes an unplugged NIC from one still being initialized, whether repeated switches work, and what happens when attaching a net qube to an initially disconnected HVM. I'd also check how the two packages will be coordinated during upgrades.

6. I would have skimmed these sentences:

   > Users reported it in QubesOS/qubes-issues#6829.

   > The issue's Linux reproducer showed this on Qubes OS 4.3.2.

   > With the libxl patch and this change, the packets arrive in the new net qube and none in the old, and the guest reaches the new net qube.

   > Written with AI assistance: Claude Fable 5.1 wrote the two commits and the test scripts, Claude Fable 5.1 and Claude Opus 5.5 wrote this text, GPT 6.3 Astra reviewed the commits and trimmed the text, the images were built and tested by the scripts on a bare-metal Qubes OS 4.3.2 host, and nothing was checked by hand.

7. Yes. I'd want to see whether the tests covered Windows as well as the Linux reproducer, and how they verified that traffic stopped reaching the old net qube without breaking networking for PV guests.
