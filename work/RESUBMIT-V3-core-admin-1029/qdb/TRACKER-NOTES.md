# Tracker notes from RESUBMIT-V3-core-admin-1029, QubesDB errors in the default_netvm loop (18 Dec 2026)

Written by Claude Opus 5.5. Not for submission as they stand. Neither note shows a security impact.

## 1. #1044's move commit loses main's recovery after a failed detach (not on main)

With the move commit of QubesOS/qubes-core-admin#1044 (`Detach the old net qube in property-set:netvm`, posted head 21dfb6c8), the detach runs in `property-set:netvm`, after `qubes.property` has stored the new value. If `detach_network()` fails, the call fails, but netvm already shows the new value and the old interface stays in the libvirt domain. Later handlers decide from the stored values, so they can skip the detach. On main the detach runs in `property-pre-set:netvm`, before the store, so a failure leaves netvm unchanged and the next change detaches again.

| Path after a failed detach | main fb2b66d8 | posted 6ffe600d | held v4 e2c47c71 | Evidence |
|---|---|---|---|---|
| repeat `qvm-prefs <q> netvm ''` | detaches again | exit 0, no detach | detaches again | scratch arm 6; live runs H and J (run R) |
| repeat `qvm-prefs -D <q> netvm`, default none | detaches again | exit 0, no detach | exit 0, no detach | scratch arm 7 |
| repeat `qvm-prefs -D <q> netvm`, default another net qube | detaches and attaches | exit 0, no detach, no attach | exit 0, no detach, no attach | scratch arm 8 |
| after a failed change to none, a change to a running net qube | n/a (netvm unchanged) | attaches without detaching the stale interface | same | read from the code (patch round 3, Gemini 4 Neon) |
| any retry: connected-ips of the original old net qube | refreshed | not refreshed (the stored old value is the new one) | same | read from the code (patch round 3) |

Scratch arms: qdb-loop/out-scratch5/ in the CI container, the detach failing once. The live method in run R removed the vif with `xl network-detach` first, so no traffic used a leftover interface; a real detach failure with the vif still attached wasn't tested.

Why only one path is fixed in v4: the patch council blocked twice on the repeated change to none, and one condition (`or newvalue is None`) restores it without changing an existing test. The reset paths need `on_property_reset_netvm()` to stop skipping when the stored value already equals the default, which also covers reapplying the default (test_210). So they need a decision based on the attached interface (the libvirt XML, as `detach_network()` reads it), or a fail-closed rule. That is the question of our 23:20 UTC reply to ben-grande (whether a failed detach should block traffic through the old net qube), and his 21:15 UTC comment ("I don't like how it was and neither how it is now") is about this state. The revision that answers him must settle all rows before #1044 leaves draft.

## 2. `untrusted_qdb` returns None and its callers don't check (also on main)

`QubesVM.untrusted_qdb` returns None when qubesd can't connect to a running qube's QubesDB daemon (qubes/vm/qubesvm.py:1205-1213). `reload_connected_ips()`, `reload_firewall_for_vm()`, `set_mapped_ip_info_for_vm()` and `update_qdb_netvm_entries()` call `.write()` or `.rm()` on it without a check, so they raise AttributeError. In the default_netvm loop this stops the later qubes, on main fb2b66d8, on #1044's posted tree and on the held revision alike (scratch arm 5, `qdb-new-netvm-no-connection`, in qdb-loop/out-scratch/). It needs a running net qube whose QubesDB daemon qubesd can't reach, for example one that is still starting. Not run live; no user report.
