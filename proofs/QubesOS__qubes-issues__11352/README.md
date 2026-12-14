# qubes-firewall: stopping or restarting the service lets blocked qubes through (qubes-issues#11352), live before/after on bare-metal Qubes 4.3.2

> **Corrected 14 December 2026:** no attacker is involved, since stopping or restarting the service takes root in the firewall qube. The issue is that the [firewall documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#where-are-the-rules) says a stopped service fails closed and the service doesn't; whether the code or the documentation should change is the maintainers' call ([our reply on the issue](https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7687829732), [advisory 05](../../advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md)). The measurements below are unchanged.

> **Restored 14 December 2026:** a second publish under the same folder name (`1bca169`, 12 December 15:33 UTC) replaced this record's files with another run's. This record is the one that [advisory 05](../../advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md) and our comment on `QubesOS/qubes-issues#11352` cite, so its files are back. The other run is kept at the end of this page, and its files (`e2e-fw.sh`, `e2e-fw-partA.log`, `netns-*`, `unittest-*`) stay in this folder.

Issue: `QubesOS/qubes-issues#11352` (filed by emanruse). Tracker advisory 05.

With the shipped `qubes-core-agent-4.3.48`, `systemctl stop qubes-firewall` in the firewall qube deletes the `qubes-firewall` nftables tables, and a qube whose only `qvm-firewall` rule is `drop` gets its packets forwarded upstream. A burst of `systemctl restart` also lets packets through. With the patch (`0001-...patch`, 2 files, 16+/4-), the tables stay in place on stop with their `policy drop` forward chain, so nothing passes, and `init()` replaces the tables in one nft transaction.

## Result

Packets from `e2e-b2b-cli` (rule: `drop`) to `198.51.100.77` (UDP 53531 + TCP SYN to port 80) seen by `tcpdump` in the upstream qube `e2e-b2b-net`:

| Step | shipped 4.3.48 | patched (`4.3.48-1.b2b.fix05`) |
|---|---|---|
| A. service running | 0 packets | 0 packets |
| B. after `systemctl stop qubes-firewall` | **6 packets** (all 3 UDP + 3 SYN) | 0 packets |
| C. `systemctl start` again | 0 packets | 0 packets |
| D. 5x `systemctl restart` while sending every 20 ms | **8 packets** | 0 packets |
| E1. regression: rule `accept`, service running | 6 packets | 6 packets |
| E2. regression: rule `drop` again | 0 packets | 0 packets |

dom0 shows the `drop` rule the whole time (`qvm-firewall e2e-b2b-cli list` in step B).

Extra check (`fw05-extra-*.txt`): after `kill -9` of the service (it comes back through `Restart=on-failure`), the shipped package adds a second copy of the base rules and of every `jump` in the existing tables; with the patch the tables are replaced, so there are no duplicates. This is a side effect, not a leak.

## Trade-off

With the patch, a stopped `qubes-firewall` blocks new connections from all qubes behind the firewall qube (established ones keep working through `ct state established,related accept`). That is what the [firewall documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#where-are-the-rules) already says ("If the service is stopped ... the firewall will fail closed"). Someone who stops the service on purpose to lift all filtering would now have to delete the tables by hand.

## Environment

- Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41`, dom0 boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`, KSM off.
- Topology: `e2e-b2b-cli` -> `e2e-b2b-fw` (provides network, `qubes-firewall` enabled by Qubes) -> `e2e-b2b-net` (provides network, `tcpdump` on all interfaces). All from clones of `fedora-44-xfce`; `tcpdump-4.99.6-3.fc44` added to the clone for the capture.
- Stock: shipped `qubes-core-agent-4.3.48-1.fc44` (`firewall.py` md5 `afb7ff8bb317bc5d9b07bda09a6d7b70`).
- Patched: `qubes-core-agent-4.3.48-1.b2b.fix05.fc44` built from tag `v4.3.48` (`e1cf5585`) + the patch with the repo's `rpm_spec/core-agent.spec.in` in a `fedora:44` container (`build.sh`, `inner.sh`, `runbuilds.sh`), installed in a second template clone with `rpm -Uvh --oldpackage` (`firewall.py` md5 `e9725c868dda55e83dc31b5bcfa48265`). The patch applies unchanged to `main` (`573c5c05`).
- Unit tests: `qubesagent/test_firewall.py` 22/22 on `v4.3.48` + patch and on `main` + patch; on unpatched `main` the updated `test_006_init` and `test_007_cleanup` fail (`unit-firewall.txt`, `unit-main.txt`).

## Logs

`fw05-before.txt`, `fw05-after.txt` (steps A-E), `fw05-extra-before.txt`, `fw05-extra-after.txt` (crash-restart), scripts `setup-fw.sh`, `run-fw05.sh`, `run-fw05-extra.sh`, `send.py`.

## Not covered

- Only IPv4 was captured (the patch handles the `ip6` table the same way; covered by the unit tests).
- Interaction with open PR [QubesOS/qubes-core-agent-linux#680](https://github.com/QubesOS/qubes-core-agent-linux/pull/680) (`KillMode=mixed`, which also tests the `cleanup()` input) was not tested; whichever merges second needs a one-line test update.
- All throwaway qubes were removed afterwards.

## Second record: the same test with the change applied to the installed file (published 12 December 15:33 UTC)

End-to-end record for the fix on branch `i5-stop-keep-drop` of `QubesOS/qubes-core-agent-linux`
(base `main` 573c5c057134b6966c2d507e671d7f55dfbd5e1b; patch `0001-qubes-firewall-keep-forwarding-blocked-while-stopped.patch`).

### Result (bare-metal Qubes OS 4.3, real Xen, 12 Dec 2026)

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

### Environment

- Host: bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `xen-runtime-4.19.6-7.fc41`, dom0 kernel
  `6.18.66-2.qubes.fc41`), KSM off.
- Qubes: three throwaway AppVMs on `fedora-44-xfce` (`qubes-core-agent-networking-4.3.48-1.fc44`,
  `nftables-1.1.6-2.fc44`): client -> net qube running `qubes-firewall` -> stand-in uplink qube. The uplink qube
  counts arriving packets with an nft counter in prerouting. The host has no real network for qubes, so nothing
  left the machine.
- The installed `qubesagent/firewall.py` was byte-identical to upstream `main` 573c5c0 and `release4.3`
  (md5 `afb7ff8bb317bc5d9b07bda09a6d7b70`). The fix was applied to that file inside the net qube (diff shown in
  the log); the net qube's root volume is discarded when it shuts down.

### Files

- `e2e-fw.sh`: the script that ran in dom0 (parts A and B; part A is this issue).
- `e2e-fw-partA.log`: full output of the run used for the table above (part A). Part B of that same run was
  disrupted by another test restarting qubesd and is published separately for the IPv6 item.
- `netns-pre-fix.log`, `netns-post-fix.log`, `netns_stop_restart.py`: the same scenario with the real
  `init()`/`apply_rules()`/`cleanup()` against nft 1.0.9 in network namespaces (supporting).
- `unittest-pre-fix.log`, `unittest-post-fix.log`: upstream `qubesagent/test_firewall.py` (22 tests); the updated
  `test_006_init`/`test_007_cleanup` fail on `main` and pass with the fix.

### Not covered

- An RPM built from the branch was not installed; the changed lines were applied to the installed file (diff in the log).
- Debian templates were not run end to end (same Python file, same nft rules).
- `QubesOS/qubes-issues#10859` (an error message on stop on Fedora 43) was not reproduced or addressed.
