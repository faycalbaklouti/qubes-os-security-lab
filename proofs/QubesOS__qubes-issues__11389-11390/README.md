# sys-gui Salt pillar render and qubes-builderv2 checks behind qubes-issues#11389 and #11390

PyYAML rendering of the real pillar templates, and qubes-builderv2 unit tests plus a traversal check, in containers. Not a Qubes OS run.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`salt-pillar-render.log`](salt-pillar-render.log) | 1310 |
| [`builderv2-pytest.log`](builderv2-pytest.log) | 692 |
| [`builderv2-checks.log`](builderv2-checks.log) | 1167 |
| [`builderv2-checks-v2.log`](builderv2-checks-v2.log) | 359 |
