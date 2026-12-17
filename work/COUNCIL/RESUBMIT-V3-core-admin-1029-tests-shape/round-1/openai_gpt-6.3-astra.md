BLOCKING: none

NON-BLOCKING:
- Scope | The smallest regression test switches a running HVM’s net qube and checks that only the new one can answer. Both tests do that. The production fixes belong to qubes-vmm-xen#231 and qubes-vmm-xen-stubdom-linux#78.
- State ownership | `NetVMMixin.on_property_pre_set_netvm` and `on_property_set_netvm` own detachment and attachment (`qubes/vm/mix/net.py:597-650`). The diff reads the stubdomain’s vifs once (`qubes/tests/integ/network.py:1108-1111`) and defines the switch and connectivity check once (`1113-1119`). Both tests select HVM mode and start the guest (`1127-1128`, `1139-1143`), then check opposite vif expectations (`1129`, `1144`) and call the same switch helper (`1130`, `1145`).
- Existing fixtures | I searched `qubes/` for stubdomain vif lookups, netvm changes and address removal. The tests reuse `VmNetworkingMixin.setUp`, `configure_netvm`, `run_cmd`, `ping_ip`, `ping_deadline_ip`, `SystemTestCase.start_vm` and `QubesVM.stubdom_xid`. The existing paused-switch helpers at `network.py:295-364` shut down or remove the old provider, so they cannot substitute for this live switch.
- Deletions | None. Neither test exercises only a guard. The vif assertions distinguish the two network paths. Removing the old address prevents a false pass, as the earlier run with `test0` down demonstrated. The supplied stock, fixed and reverted runs show the emulated-card test failing, passing and failing again at the final ping.
- Coverage limits | Keep the distinction explicit: `network.py:1132-1145` exercises an emulated NIC under Linux, not the Windows guest requested in [the review](https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947973959). The inherited IPv6 fixture also runs these checks with IPv4 pings (`network_ipv6.py:36-57`). Neither establishes Windows or IPv6 traffic coverage.
- Changes beyond the bug | No production operators, defaults, public behaviour or existing tests change. The kernel options apply only to the second test guest. The reviewed tree is `a5de6b3fc8415a926755a2fcdab008b6c6e1ddcc`.

CHOICE: n/a

VERDICT: ship
