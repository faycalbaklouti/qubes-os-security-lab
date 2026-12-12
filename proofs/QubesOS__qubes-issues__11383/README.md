# qvm-backup-restore tests behind qubes-issues#11383

Unit and regression tests of qubes-core-admin-client in a container. The bare-metal run of the PR (hand-ported to 4.3.36) is in trace 66, part 6.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`backup-prefix.log`](backup-prefix.log) | 2911 |
| [`backup-postfix.log`](backup-postfix.log) | 98 |
| [`v2-regression-base.log`](v2-regression-base.log) | 15424 |
| [`v2-regression-v2.log`](v2-regression-v2.log) | 590 |
| [`scrypt-param-probe.log`](scrypt-param-probe.log) | 916 |
