# Live runs H and J, bare-metal Qubes OS 4.3.2 (18 Dec 2026, 01:00-01:12 and 01:24-01:28 UTC)

Run H's "revision" arm used the intermediate build 4.3.53-1.r1044q (live branch 6860929b: the QubesDB catch only, tree eef8d9d6 on main). Run J used the held revision v4, 4.3.53-1.r1044r (live branch 3559a2d4: also the detach on every change to no net qube, tree e2c47c71 on main, sha256 029f02a7...), on the same boot, under the same lock rules (SWAP.log START 01:24:23Z, END 01:28:46Z). Run J's G, H and H2 results equal run H's revision arm; only R changed:

| Run J, v4 | Result |
|---|---|
| G, the libvirt detach failure for qube-2 | exit 0, one warning for qube-2; qube-1 and qube-3 on net-b and reaching it; net-b saved |
| regression cases | ordinary switch, same default (vifs kept), refused change to halted net-c (exit 1, nothing changed), paused qube (deferred, moved on unpause), failing direct change (exit 1): as before |
| H, qube-2's QubesDB daemon stopped | exit 0, one `DisconnectedError` warning for qube-2; qube-1 and qube-3 on net-b, reaching only net-b; net-b saved |
| H2, net-b's QubesDB daemon stopped | exit 0, warnings for default-dvm and the three clients; all three without a vif; net-b saved |
| R, `qvm-prefs qube-2 netvm ''` twice while libvirt's detach fails | first: exit 1, libvirtError, netvm none, interface still in libvirt's XML; second: exit 1, libvirtError again (the detach is retried, as on stock) |

Restore after run J: stock reinstalled, `rpm -V` the same as before, default_netvm unset in qubesd and qubes.xml before the test qubes were removed, 0 left, LOCK released.

## Run H

Host: bare-metal Qubes OS 4.3.2 dom0, KSM off (run=0), boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd, under /root/e2e/LOCK (SWAP.log START 01:00:23Z, END 01:12:04Z). Packages, in this order: signed stock qubes-core-dom0-4.3.53-1.fc41 (sha256 a76c08f5...), the posted #1044 package 4.3.53-1.r1044 (sha256 a93b0b4a..., built from bf313f8c), the revision 4.3.53-1.r1044q (sha256 d0faf557..., built from 6860929b), stock again. Both rebuilds use the repository's spec on release tag 4.3.53 (16d5a733); their app.py and net.py changes equal the PR's line for line. Test qubes: net-a and net-b running, net-c halted, three running PVH clients (qube-1, qube-2, qube-3) that follow default_netvm; the loop also visits the halted AppVM default-dvm (first by name) and three templates. Log: logs/live/run-h.log, one qubesd journal per switch in logs/live/.

Failure methods. QubesDB: `qvm-features <qube> service.e2e-qdb-probe 1` makes qubesd write into that qube's QubesDB (read back "1", then removed), so its connection is open; then the qube's dom0-side qubesdb-daemon is stopped. The dry check on stock showed the next qubesd write failing with `qubesdb.DisconnectedError: QubesDB disconnected`. libvirt detach: `xl network-detach <qube> 0` removes the vif behind libvirt's back, so libvirt's own detach fails ("An error occurred, but the cause is unknown").

Run H: `qubes-prefs default_netvm net-b` while qube-2's QubesDB daemon is stopped.

| Package | Exit | Default in qubesd / qubes.xml | qube-1 | qube-2 | qube-3 |
|---|---|---|---|---|---|
| posted | 1, unhandled `DisconnectedError` from `create_qdb_entries()` (qubesvm.py:2780) | net-b / net-a | vif on net-b, reaches net-b | no vif | vif on net-a, reaches net-a only, netvm shows net-b |
| revision | 0, one "Cannot update network" warning for qube-2 with `DisconnectedError` | net-b / net-b | vif on net-b, reaches net-b | no vif | vif on net-b, reaches net-b only |

(On release 4.3.53 the client's QubesDB write in the switch is `create_qdb_entries()`; main calls `update_qdb_netvm_entries()` there.)

Run H2: the same with net-b's QubesDB daemon stopped (a shared failure).

| Package | Exit | Default in qubesd / qubes.xml | Clients |
|---|---|---|---|
| posted | 1, unhandled `DisconnectedError` from net-b's `reload_connected_ips()` (net.py:559); the loop stops at the halted default-dvm, the first qube | net-b / net-a | all three keep their net-a vif and reach net-a; their netvm shows net-b |
| revision | 0, "Cannot update network" warnings for default-dvm, qube-1, qube-2 and qube-3, each with `DisconnectedError` | net-b / net-b | all three without a vif; they reach neither net qube |

Run R: `qvm-prefs qube-2 netvm ''` twice while libvirt's detach fails.

| Package | First attempt | Second attempt |
|---|---|---|
| stock | exit 1, libvirtError; netvm stays the default net-a | exit 1, libvirtError again (the detach is retried) |
| posted | exit 1, libvirtError; netvm is now none; the interface stays in libvirt's XML | exit 0, nothing logged; the interface stays |
| revision | same as posted | same as posted |

Run G on the revision (libvirt detach failure for qube-2, then the regression cases, each from a reset state): `qubes-prefs default_netvm net-b` exited 0 with one "Cannot update network" warning for qube-2; qube-1 and qube-3 moved to net-b and reached it; qubes.xml saved net-b; restarting qube-2 connected it to net-b. Ordinary switch: all three moved and reached net-b. Same default again: all vifs kept, qube-1 reached net-a. Change to the halted net-c: exit 1, nothing changed. qube-3 paused during a change: it kept its net-a vif with deferred-netvm-original=net-a, and after unpausing it moved to net-b and reached it. A direct `qvm-prefs qube-2 netvm net-b` whose detach fails: exit 1.

Restore: stock reinstalled, `rpm -V qubes-core-dom0` the same as before, default_netvm unset in qubesd ("D None") and in qubes.xml (no element) before the test qubes were removed, 0 test qubes left, LOCK released.

Unit and CI (CI container `localhost/qubes-ci-ca`): test_212's new QubesDB subtest fails on the posted head plus only the test delta, passes on the revision and fails with only `qubesdb.Error` removed; main plus the revised tests commit fails test_210, test_211 and all three test_212 subtests; commits 1 and 2 alone pass the existing default_netvm tests and qubes/tests/vm/mix/net.py. Full suite: 51 failures and errors on the revision and on main, the same lines (TC_80_QubesInitialPools, storage_file, storage_reflink, selftest); the revision passes 3 more tests and 3 more subtests. black (134 files unchanged), pylint (10.00/10) and mypy (the same 3 errors) match main.
