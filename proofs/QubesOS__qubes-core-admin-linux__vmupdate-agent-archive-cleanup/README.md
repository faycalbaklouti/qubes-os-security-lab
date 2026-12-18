# qubes-vm-update leaves a temporary directory in dom0 /tmp per updated qube

Every qube that the updater updates leaves a temporary directory in dom0 until the next reboot. `qubes-vm-update` leaves `/tmp/tmpXXXXXXXX/` with an `agent.tar.gz` in it. On Qubes OS 4.3.2 two updates left two such directories, with the installed 4.3.26 package and with `main`, and none with the fix. The runs were on 12 December 2026, and the logs are [`logs/f02-before.log`](logs/f02-before.log), [`logs/f02-main.log`](logs/f02-main.log) and [`logs/f02-after.log`](logs/f02-after.log). The impact is low.

`QubeConnection.transfer_agent()` builds the update agent archive in `tempfile.mkdtemp()` and never removes it. The archive has 91 KB with the 4.3.26 package, and 44 KB from a `main` checkout. The fix builds it in a `TemporaryDirectory`: [`0001-vmupdate-remove-the-local-agent-archive-after-copyin.patch`](0001-vmupdate-remove-the-local-agent-archive-after-copyin.patch).

Not sent upstream. No user has reported the problem, and the Qubes maintainers asked to [put problems that users reported first](http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html). The patch stays in this record.

The original report had two more parts, and neither is new. Unbounded reading of the update log and of the agent output was already fixed on `main` by 5072bfb ("vmupdate: limit how much output from a qube is kept", not in 4.3.26). The `0664` mode of the in-qube `update-agent.log` has no effect on dom0 once that limit is in place.

## Result

| Run, 2 updates each | `/tmp/tmp*` directories left in dom0 | Update result |
|---|---|---|
| installed 4.3.26 | 2, `agent.tar.gz` of 91246 bytes each | OK, exit 0 |
| `main` f2120f6 | 2, `agent.tar.gz` of 44123 bytes each | OK, exit 0 |
| `main` + fix | 0 | OK, exit 0 |

With the fix the update log also shows the agent's exit code as 0.

The end of the run with 4.3.26, lines 12 to 15 of [`logs/f02-before.log`](logs/f02-before.log):

```text
### dom0 /tmp after:
  user 700 /tmp/tmp9ia3dxsh: 91246 agent.tar.gz
  user 700 /tmp/tmpxb0mez7o: 91246 agent.tar.gz
  count=2
```

With the fix, lines 14 and 15 of [`logs/f02-after.log`](logs/f02-after.log):

```text
### dom0 /tmp after:
  count=0
```

The new unit test `test_transfer_agent_removes_local_archive` fails on `main` and passes with the fix. All 46 tests in `vmupdate/tests` pass, and black, pylint and mypy are clean ([`logs/f02-unit.log`](logs/f02-unit.log)).

## Environment

A live Qubes OS 4.3.2 dom0, boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, with the stock `qubes-core-dom0-linux-4.3.26-1.fc41` and `rpm -V` clean before and after. The updated qube was a throwaway app qube on `debian-13-xfce`, running, with the default net qube, and removed afterwards. `main` `f2120f6` and `main` plus the fix ran from a copy of the `vmupdate` package through `PYTHONPATH`, and the logs print `vmupdate loaded from ...`.

## Files

| File | What it holds |
|---|---|
| [0001-vmupdate-remove-the-local-agent-archive-after-copyin.patch](0001-vmupdate-remove-the-local-agent-archive-after-copyin.patch) | the fix |
| [logs/](logs/) | the three runs, the unit tests and the test script |
| [traces.md](traces.md), [tested-paragraph.md](tested-paragraph.md) | the runs as folds, and the test summary written for a PR description |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
