A running HVM that uses its emulated network card keeps sending traffic through its old net qube after a switch (QubesOS/qubes-issues#6829). QubesOS/qubes-vmm-xen#231 (libxl) and QubesOS/qubes-vmm-xen-stubdom-linux#78 (stubdomain) fix it. This PR adds regression tests.

Untrusted software in an HVM that uses its emulated network card (no Xen PV network driver, for example Windows without Qubes Windows Tools) controls that qube's traffic. If the user switches the running HVM to another net qube (for example sys-whonix or a VPN qube) or to none, traffic still leaves through the old net qube, bypassing the user's choice. On stock Qubes OS 4.3.2, the emulated-card test fails at the last ping after the switch.

The IPv6 class inherits both tests from `VmNetworkingMixin`. After switching the running HVM, each test deletes the address from the old net qube so only the new one can answer the next ping. test_115 checks that the stubdomain has no vif after Linux unplugs the emulated card at boot. test_116 keeps the emulated card in use, routing traffic through the stubdomain's vif. Merge after both fixes, or test_116 will fail.

No Windows test: automatic template discovery skips Windows. A Windows qube with the Qubes Windows Tools network driver also lost its address after a switch until `network-setup.exe` ran again, which I asked about in the review thread.

[collapsed: Testing and verification]

[collapsed: Stock packages (xen 4.19.6-7, Linux stubdomain 4.3.4-1)]

[collapsed: With the builds of QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78]

[collapsed: Stock packages again]

QubesOS/qubes-issues#6829

Requires: https://github.com/QubesOS/qubes-vmm-xen/pull/231
Requires: https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78

Written with AI assistance: Claude Opus 5.5 wrote the tests and this text, GPT 6.3 Astra reviewed the tests and trimmed the text, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host with no check by hand.
