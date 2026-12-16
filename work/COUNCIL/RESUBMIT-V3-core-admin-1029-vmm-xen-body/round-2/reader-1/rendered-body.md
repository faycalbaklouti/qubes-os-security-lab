Untrusted software in a running HVM using the emulated network card controls only its own traffic, but that traffic still leaves through the old net qube after the user switches net qubes or selects none. `qvm-prefs` and Qube Manager show the new value, so a change meant to cut the qube off or to route it through sys-whonix or a VPN qube silently does nothing until the qube restarts. Windows without the Qubes Windows Tools network driver is the common case. Users reported it in QubesOS/qubes-issues#6829. The issue's Linux reproducer showed both failures on Qubes OS 4.3.2.

libxl creates the stubdomain's vif, which carries the emulated NIC's traffic, only at startup. When qubesd changes the net qube through libvirt, only the guest's vif changes.

On hot-remove, libxl removes the matching stubdomain vif before the guest's. On hot-add, it copies the NIC to the stubdomain as at creation, replacing any vif an older toolstack left at that devid. If the stubdomain's add fails, libxl tries to remove the vifs the operation created and returns the error. This follows libxl's PCI hot-plug sequence for the guest and stubdomain. marmarek asked for this fix on QubesOS/qubes-core-admin#1029.

The Linux stubdomain image needs STUBDOM_PR_URL to bridge the vif that arrives after boot. With this patch alone, changing net qubes cuts off the emulated NIC until the qube restarts if the stubdomain is running the old image. MiniOS stubdomains cannot hot-plug, so the old vif is removed and the new one stays unused until the qube restarts (not tested).

0631 is in the upstreamable 600 band and applies cleanly to Xen 4.22.0 and master. I cannot certify the DCO under a pseudonym, so a maintainer must add the missing Signed-off-by to take it upstream. Please review rollback in `nic_add_undo()`.

[collapsed: Testing and verification]

[collapsed: Stock packages: the stubdomain's vif stays on net-a (domid 4347)]

[collapsed: With this patch and the stubdomain change: the vif moves to net-b (domid 4348), and netvm none removes it]

[collapsed: PV-driver HVM with both changes: its stubdomain drops the new vif, the route stays on the guest's vif]

QubesOS/qubes-issues#6829
Requires: STUBDOM_PR_URL

Written with AI assistance: Claude Fable 5.1 wrote the patch and the test scripts, Claude Fable 5.1 and Claude Opus 5.5 wrote this text, GPT 6.3 Astra reviewed the patch and trimmed the text, the packages were built and tested by the scripts on a bare-metal Qubes OS 4.3.2 host, and nothing was checked by hand.
