# qubes-vm-update leaves a temporary directory in dom0 /tmp per updated qube

Status: confirmed end to end on Qubes OS 4.3.2, low impact, fix ready (planned PR on
QubesOS/qubes-core-admin-linux, not posted yet).

`QubeConnection.transfer_agent()` builds the update agent archive in `tempfile.mkdtemp()` and never
removes it, so every updated qube leaves `/tmp/tmpXXXXXXXX/agent.tar.gz` in dom0 (91 KB with the
4.3.26 package, 44 KB from a main checkout) until the next reboot. The fix builds it in a
`TemporaryDirectory`.

The other parts of the original lead are not new: unbounded reading of the update log and agent
output was already fixed on main by 5072bfb ("vmupdate: limit how much output from a qube is
kept", not in 4.3.26), and the `0664` mode of the in-qube `update-agent.log` has no effect on
dom0 once that limit is in place, so neither is submitted.

## Environment

- Live Qubes OS 4.3.2 dom0, boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`,
  `qubes-core-dom0-linux-4.3.26-1.fc41` (stock, `rpm -V` clean before and after).
- Throwaway AppVM on `debian-13-xfce`, running, default netvm; removed afterwards.
- main `f2120f6` and main + fix were run from a copy of the `vmupdate` package with
  `PYTHONPATH` (`vmupdate loaded from ...` is printed in the trace).

## Result

| Run (2 updates each) | `/tmp/tmp*` dirs left in dom0 | Update result |
|---|---|---|
| installed 4.3.26 | 2 (`agent.tar.gz`, 91246 bytes each) | OK, exit 0 |
| main f2120f6 | 2 (`agent.tar.gz`, 44123 bytes each) | OK, exit 0 |
| main + fix | 0 | OK, exit 0, agent exit code 0 in the update log |

Unit tests: the new `test_transfer_agent_removes_local_archive` fails on main and passes with the
fix; all 46 `vmupdate/tests` pass; black, pylint and mypy are clean.

## Files

- `0001-vmupdate-remove-the-local-agent-archive-after-copyin.patch`
- `traces.md`, `logs/`
