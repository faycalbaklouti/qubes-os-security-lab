1. This fixes live net qube switching for HVMs that use an emulated network card. The stubdomain needs to connect that card to the new net qube, and a companion libxl change supplies the interface it needs.

2. Traffic continues through the old net qube even though `qvm-prefs` shows the new one. This affects HVMs without a Xen PV network driver, commonly Windows guests without the Qubes Windows Tools network driver. Untrusted guest software can therefore bypass the user's network choice.

3. An `mdev` rule runs the existing bridge setup when a new vif appears. It discards the vif when the guest has unplugged the emulated NIC or started without a net qube. The standard stubdomain image now runs `mdev` too.

4. The current bridge setup runs only at boot. Sharing it with the hotplug handler lets the emulated NIC follow later switches. Discarding unnecessary vifs prevents the net qube from routing traffic through the stubdomain instead of the guest's own interface.

5. I'd check repeated switches, disconnecting and reconnecting, and starting without a net qube. I'd also check both stubdomain images, whether DHCP renewal changes the gateway behavior, and how the two packages will be released together. The loss of connectivity for running HVMs with the old image needs an upgrade note.

6. I would have skimmed these sentences:
   - “Users reported it in QubesOS/qubes-issues#6829.”
   - “The issue's Linux reproducer showed this on Qubes OS 4.3.2.”
   - “Written with AI assistance: Claude Fable 5.1 wrote the two commits and the test scripts, Claude Fable 5.1 and Claude Opus 5.5 wrote this text, GPT 6.3 Astra reviewed the commits and trimmed the text, the images were built and tested by the scripts on a bare-metal Qubes OS 4.3.2 host, and nothing was checked by hand.”

7. Yes. I'd want to see how the tests established that traffic stopped reaching the old net qube, whether they covered an actual Windows guest, and which upgrade combinations were tested.
