Untrusted software in an HVM without a Xen PV network driver, such as Windows without the Qubes Windows Tools network driver, keeps sending traffic through the old net qube after the user changes netvm while the HVM runs. `qvm-prefs`, `qvm-ls` and Qube Manager show the new value, so the user believes the qube is cut off, or routed through sys-whonix or a VPN qube, when it isn't. The issue's Linux reproducer showed this on Qubes OS 4.3.2. After `qvm-prefs <hvm> netvm <other>` exited 0, 19 of its packets in 20 s still arrived in the old net qube and none in the new one. With netvm set to none, they kept arriving too.

The stubdomain backs the emulated card with its own network interface, but a netvm change moves only the guest's interface. Until the toolstack moves the stubdomain's interface too, qubesd refuses a netvm change while the qube's stubdomain has a network interface. The error says to shut the qube down first. The Linux stubdomain removes its interface when the guest's PV drivers unplug the emulated card, so an HVM with PV network drivers can still switch while running.

This is the stopgap andrewdavidwong suggested in https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3746907171. The real fix belongs in libxl and the stubdomain. The check looks at the stubdomain's interface and not at `virt_mode`, because "checking for HVM virt_mode is not enough reason" (ben-grande, https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3755129181). The interface identifies affected qubes.

 A `default_netvm` change checks all qubes using the default before detaching any. A change or reset is refused if any affected HVM runs on the default net qube, and the error names that qube. For a paused HVM using its emulated card, qubesd now refuses the change immediately instead of waiting for resume (code review only, untested).

The first commit fixes the bug; the second adds one test per existing test class.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Related to QubesOS/qubes-issues#6829
