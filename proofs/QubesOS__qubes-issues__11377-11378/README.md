# qubes-core-qrexec harness and CI runs behind qubes-issues#11377 and #11378

Fedora 41 and 44 containers: ASan/UBSan harness with a 4096-byte ring, in-repo socket and policy tests before and after, full ./run-tests, fuzzers and pylint. Not a Qubes OS run.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`01-02-qrexec-fc41.log`](01-02-qrexec-fc41.log) | 278605 |
| [`01-02-qrexec-fc44.log`](01-02-qrexec-fc44.log) | 264510 |
| [`01-02-pylint-fc41.log`](01-02-pylint-fc41.log) | 9528 |
| [`01-02-pylint-fc44.log`](01-02-pylint-fc44.log) | 9518 |
