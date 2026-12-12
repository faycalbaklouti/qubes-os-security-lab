# qvm-create-windows-qube install.sh checks behind qubes-issues#11392

The real install.sh with real git and gpg and mocked qvm-* commands. Not run in dom0.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`pre-qubes.log`](pre-qubes.log) | 451 |
| [`post-qubes.log`](post-qubes.log) | 456 |
| [`upstream-signature-checks.log`](upstream-signature-checks.log) | 624 |
| [`test_qvm_create_windows_qube.sh`](test_qvm_create_windows_qube.sh) | 7951 |
