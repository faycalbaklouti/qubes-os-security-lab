# qubes-firewall: stopping or restarting the service lets blocked qubes through (qubes-issues#11352), live before/after on bare-metal Qubes 4.3.2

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
