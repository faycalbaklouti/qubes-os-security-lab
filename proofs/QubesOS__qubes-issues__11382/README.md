# anti-evil-maid label harness behind qubes-issues#11382

Container simulation with the real anti-evil-maid scripts, lsblk from util-linux 2.40.4 and a loop device; no TPM boot, no dom0.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`aem-label-mount-prefix.log`](aem-label-mount-prefix.log) | 323 |
| [`aem-patch-checks.log`](aem-patch-checks.log) | 1241 |
| [`aem-lsblk-host.log`](aem-lsblk-host.log) | 60 |
