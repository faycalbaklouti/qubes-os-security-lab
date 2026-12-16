Untrusted software in a running HVM that drives the emulated network card (no Xen PV network driver; Windows without the Qubes Windows Tools network driver is the common case) can bypass the user's choice of net qube by controlling only its own traffic: after a live netvm change, traffic still leaves through the old net qube while `qvm-prefs` shows the new one. Users reported it in QubesOS/qubes-issues#6829. On a bare-metal Qubes OS 4.3.2 host the issue's Linux reproducer showed 20 packets in 20 s still arriving in the old net qube after the change; with the libxl patch and this change they arrive in the new one and none in the old, and the guest reaches the new net qube.

The stubdomain bridges its vif (`eth0`) into `br0` only at boot, leaving later vifs unused. An mdev rule now runs the same setup for a vif that appears after boot, so the emulated NIC follows the guest to the new net qube. `mdev` now runs in both images, including the standard one used by HV​​Ms without audio or `stubdom-qrexec`. If the guest's PV driver unplugged the emulated NIC at boot or the qube started without a net qube, the handler drops the new vif as `qemu-ifdown` does on unplug; otherwise the net qube may prefer the route through the stubdomain over the guest's own vif. Boot and hotplug share one script that handles only the vif of `nic0` and uses only existing BusyBox applets.

VMMXEN_PR_URL is required to add a stubdomain vif on each change of net qube; otherwise the handler never runs after boot.

 The DHCP server still offers the original gateway address and the guest keeps using it: the net qube answers ARP for it, so traffic flows, but `ping` of the gateway address itself is not expected to work. An HVM running the old stubdomain image needs a restart to get the handler; until then, changing net qubes under the new packages cuts it off.

[collapsed: Testing and verification]

[collapsed: Both changes, standard image: the stubdomain's vif follows the guest]

[collapsed: PV-driver HVM: the handler drops the vif, the route stays on the guest's vif]

[collapsed: Stock stubdomain image with the libxl patch: cut off until restart]

[collapsed: Stock packages]

QubesOS/qubes-issues#6829
Requires: VMMXEN_PR_URL
