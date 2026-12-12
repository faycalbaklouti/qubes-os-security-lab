# qubes.GetDate and dom0 gntalloc unit tests behind qubes-issues#11373

Unit tests in Fedora containers (stalled clockvm simulated with mocks). Not a Qubes OS run; the bare-metal run of the PRs is in trace 66, parts 4 and 5.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`02-core-admin-getdate-prefix-fail.log`](02-core-admin-getdate-prefix-fail.log) | 1852 |
| [`02-core-admin-getdate-postfix-pass.log`](02-core-admin-getdate-postfix-pass.log) | 902 |
| [`03-core-admin-linux-prefix-fail.log`](03-core-admin-linux-prefix-fail.log) | 34157 |
| [`03-core-admin-linux-postfix-pass-fc41.log`](03-core-admin-linux-postfix-pass-fc41.log) | 1642 |
| [`03v2-prefix.log`](03v2-prefix.log) | 3376 |
| [`03v2-postfix.log`](03v2-postfix.log) | 717 |
