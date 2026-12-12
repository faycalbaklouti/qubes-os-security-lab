# ISO template-cache signature checks behind qubes-issues#11391

Real qubesbuilder installer Makefile target iso-templates-cache in Fedora 41 and 44 containers against a local repository serving unsigned and wrong-key template RPMs; no full ISO build.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`prefix.log`](prefix.log) | 3931 |
| [`postfix.log`](postfix.log) | 4266 |
| [`prefix-fc44.log`](prefix-fc44.log) | 3738 |
| [`postfix-fc44.log`](postfix-fc44.log) | 4135 |
| [`verify-v2-fc41.log`](verify-v2-fc41.log) | 3209 |
| [`verify-v2-fc44.log`](verify-v2-fc44.log) | 3209 |
