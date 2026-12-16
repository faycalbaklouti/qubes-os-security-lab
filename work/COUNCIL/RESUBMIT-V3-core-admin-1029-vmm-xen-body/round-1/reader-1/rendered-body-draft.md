Untrusted software in a running HVM using the emulated network card controls only its own traffic, but that traffic still leaves through the old net qube after the user switches net qubes or selects none. `qvm-prefs` and Qube Manager show the new value, so a change meant to cut the qube off or to route it through sys-whonix or a VPN qube silently does nothing until the qube restarts. Windows without the Qubes Windows Tools network driver is the common case; users reported it in QubesOS/qubes-issues#6829. The issue's Linux reproducer showed that traffic still reached the old net qube on Qubes OS 4.3.2 after switching net qubes or selecting none.

The stubdomain's vif carries the emulated NIC's traffic. libxl creates it only at stubdomain startup. When qubesd changes the net qube through libvirt, NIC hot-plug updates only the guest's vif.

On hot-remove, libxl removes the stubdomain's matching vif before the guest's. On hot-add, it copies the NIC to the stubdomain as at creation, replacing any vif an older toolstack left at that devid. If the stubdomain's add fails, libxl removes the newly created vifs and returns the error.  This follows libxl's PCI hot-plug sequencing for the guest and stubdomain, as requested in QubesOS/qubes-core-admin#1029.

The Linux stubdomain image needs STUBDOM_PR_URL to bridge the vif that arrives after boot; with this patch alone, a change of net qube cuts the emulated NIC off instead of leaving it on the old net qube. Changing net qubes cuts off an HVM running the old stubdomain image until the qube restarts. MiniOS stubdomains cannot hot-plug, so the old vif is removed and the new one stays unused until the qube restarts (not tested).

The 600 band is for upstream Xen patches; this one applies cleanly to 4.22.0 and master. I cannot certify the DCO under a pseudonym, so the patch lacks a Signed-off-by. A maintainer taking it upstream must sign it off. Please review the untested rollback in `nic_add_undo()`.

[collapsed: Testing and verification]

[collapsed: Stock packages: the stubdomain's vif stays on net-a (domid 4290)]

[collapsed: With this patch and the stubdomain change: the vif moves to net-b (domid 4291), and netvm none removes it]

[collapsed: PV-driver HVM with both changes: its stubdomain drops the new vif, the route stays on the guest's vif]

QubesOS/qubes-issues#6829
Requires: STUBDOM_PR_URL
