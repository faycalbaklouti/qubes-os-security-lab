Untrusted software in a running HVM that drives the emulated network card can bypass the user's choice of net qube by controlling only its own traffic. After a live switch, traffic still leaves through the old net qube while `qvm-prefs` shows the new one. Windows without the Qubes Windows Tools network driver is the common case (no Xen PV network driver). Users reported it in QubesOS/qubes-issues#6829. The issue's Linux reproducer showed this on Qubes OS 4.3.2. With both patches, packets arrive only in the new net qube, and the guest can reach it.

The stubdomain bridges its vif (`eth0`) into `br0` only at boot, leaving later vifs unused. An mdev rule repeats that setup for later vifs, so the emulated NIC follows the guest to the new net qube. `mdev` now also runs in the standard image used by HVMs without audio or `stubdom-qrexec`. If the guest's PV driver unplugged the emulated NIC at boot or the qube started without a net qube, the handler drops the new vif as `qemu-ifdown` does on unplug. Otherwise the net qube may prefer the route through the stubdomain over the guest's own vif. Boot and hotplug share a script limited to `nic0`'s vif and existing BusyBox applets.

The separate libxl patch in QubesOS/qubes-vmm-xen adds a stubdomain vif on each net qube switch. Without it, the switch doesn't trigger the handler.

The DHCP server still offers the original gateway address, and the guest keeps using it. The net qube answers ARP for it, so traffic flows, but `ping` to that address isn't expected to work. An HVM using the old stubdomain image must restart to get the handler. Until then, switching net qubes under the new packages cuts it off.

[collapsed: Testing and verification]

[collapsed: Both changes, standard image: the stubdomain's vif follows the guest]

[collapsed: PV-driver HVM: the handler drops the vif, the route stays on the guest's vif]

[collapsed: Stock stubdomain image with the libxl patch: cut off until restart]

[collapsed: Stock packages]

QubesOS/qubes-issues#6829
Requires: the libxl change in QubesOS/qubes-vmm-xen

Written with AI assistance: Claude Fable 5.1 wrote the two commits and the test scripts, Claude Fable 5.1 and Claude Opus 5.5 wrote this text, GPT 6.3 Astra reviewed the commits and trimmed the text, the images were built and tested by the scripts on a bare-metal Qubes OS 4.3.2 host, and nothing was checked by hand.
