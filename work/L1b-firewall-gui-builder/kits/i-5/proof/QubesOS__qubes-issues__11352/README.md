# qubes-firewall: stopping or restarting the service lets blocked qubes out (QubesOS/qubes-issues#11352)

End-to-end record for the fix on branch `i5-stop-keep-drop` of `QubesOS/qubes-core-agent-linux`
(base `main` 573c5c057134b6966c2d507e671d7f55dfbd5e1b; patch `0001-qubes-firewall-keep-forwarding-blocked-while-stopped.patch`).

## Result (bare-metal Qubes OS 4.3, real Xen, 12 Dec 2026)

UDP packets from a qube that reached the stand-in uplink qube:

| Step | stock 4.3.48 | with the fix |
|---|---|---|
| rule `accept`, service running (normal use) | 1 | 1 |
| rule `drop`, service running | 0 | 0 |
| rule `drop`, `systemctl stop qubes-firewall` | **1** | 0 |
| rule `drop`, service started again | 0 | 0 |
| rule `drop`, 5 restarts during 12 s of 50 ms probes | **6** | 0 |
| rule `accept` again after the restarts (regression) | 1 | 1 |

After `systemctl stop` the stock code has deleted `table ip qubes-firewall` and `table ip6 qubes-firewall`; with
the fix both tables stay (see `nft list tables` in the log). `qubes-firewall` logged no warnings in either run.

## Environment

- Host: bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `xen-runtime-4.19.6-7.fc41`, dom0 kernel
  `6.18.66-2.qubes.fc41`), KSM off.
- Qubes: three throwaway AppVMs on `fedora-44-xfce` (`qubes-core-agent-networking-4.3.48-1.fc44`,
  `nftables-1.1.6-2.fc44`): client -> net qube running `qubes-firewall` -> stand-in uplink qube. The uplink qube
  counts arriving packets with an nft counter in prerouting. The host has no real network for qubes, so nothing
  left the machine.
- The installed `qubesagent/firewall.py` was byte-identical to upstream `main` 573c5c0 and `release4.3`
  (md5 `afb7ff8bb317bc5d9b07bda09a6d7b70`). The fix was applied to that file inside the net qube (diff shown in
  the log); the net qube's root volume is discarded when it shuts down.

## Files

- `e2e-fw.sh`: the script that ran in dom0 (parts A and B; part A is this issue).
- `e2e-fw-partA.log`: full output of the run used for the table above (part A). Part B of that same run was
  disrupted by another test restarting qubesd and is published separately for the IPv6 item.
- `netns-pre-fix.log`, `netns-post-fix.log`, `netns_stop_restart.py`: the same scenario with the real
  `init()`/`apply_rules()`/`cleanup()` against nft 1.0.9 in network namespaces (supporting).
- `unittest-pre-fix.log`, `unittest-post-fix.log`: upstream `qubesagent/test_firewall.py` (22 tests); the updated
  `test_006_init`/`test_007_cleanup` fail on `main` and pass with the fix.

## Not covered

- An RPM built from the branch was not installed; the changed lines were applied to the installed file (diff in the log).
- Debian templates were not run end to end (same Python file, same nft rules).
- `QubesOS/qubes-issues#10859` (an error message on stop on Fedora 43) was not reproduced or addressed.
