# sudoers checks behind Kicksecure/systemcheck#7

Debian trixie container: visudo -c and sudo -n -l with the shipped and the patched sudoers file.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`test_results.log`](test_results.log) | 3861 |
| [`systemcheck.log`](systemcheck.log) | 2239 |
