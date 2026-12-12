# ansible-qubes length-bound tests behind Rudd-O/ansible-qubes#22

Unit tests and byte-identical transfer checks with a simulated target; not run against real qubes.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`ansible-v0-security-pytest.log`](ansible-v0-security-pytest.log) | 6658 |
| [`ansible-v1-security-pytest.log`](ansible-v1-security-pytest.log) | 557 |
| [`ansible-v1-large-transfers.log`](ansible-v1-large-transfers.log) | 234 |
| [`ansible-v1-probe-final.log`](ansible-v1-probe-final.log) | 656 |
| [`ansible-v1-master-probe-final.log`](ansible-v1-master-probe-final.log) | 293 |
