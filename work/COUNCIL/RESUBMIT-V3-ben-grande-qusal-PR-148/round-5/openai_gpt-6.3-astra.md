BLOCKING: none

NON-BLOCKING:
- The smallest fix is to restrict each firewall rule to one endpoint, limit the missing-DNS drop to client port 53, and allow audio assignment events for tagged qubes. The three commits address those three reported symptoms. | Keep all three.
- `salt/sys-wireguard/files/admin/bin/qvm-wireguard:52-73` owns endpoint validation. Lines 53-55 normalize the configuration, 58-63 split and check the two address forms, and 66-69 check the port once. | Keep the separate shell checks. The qube controls the reply, and the previous candidate failed all three multiline cases.
- `salt/sys-wireguard/files/server/qubes-firewall.d/50-sys-wireguard-var:33-36` repeats the traffic match from `set_nft_dnat()` at lines 20-27. That helper always emits a DNAT verdict. `60-sys-wireguard-nat:15-18` flushes and reloads both chains. | Keep the four drops. Each covers a distinct address family and transport.
- `salt/sys-audio/files/admin/policy/default.policy:23-26` and `salt/sys-usb/files/admin/policy/default.policy:78-81` filter the same four events. The [existing USB policy](https://github.com/ben-grande/qusal/blob/ec65bd82b62600d336563e4462609b6831d3f84b/salt/sys-usb/files/admin/policy/default.policy#L63-L65) explicitly requires synchronization with sys-audio. | Keep both copies and the pre-change events. The old audio qube loses its matching tag before the later event.
- I searched for endpoint parsers, address validators, port limits, DNS rule helpers, audio event rules and test fixtures. `salt/dom0/files/bin/qvm-port-forward:40-62` permits CIDR notation, and its port check at lines 361-374 belongs to `check_opt()`. Neither provides a reusable endpoint validator. | No helper or fixture to substitute.
- No repository tests changed. The external harness checks exit status and emitted firewall rules rather than private guards. All 22 cases passed under both awk implementations on `effefb88`. | Delete no tests. The supplied results do not establish a live run of this final tree.
- `qvm-wireguard:53-55,66-71` now selects the first active endpoint, lowercases it, rejects ports longer than five digits and changes the diagnostic. The host checks restrict characters without establishing full address validity. | Describe those limits accurately. No unrelated defaults or existing tests changed.

CHOICE: n/a
VERDICT: ship
