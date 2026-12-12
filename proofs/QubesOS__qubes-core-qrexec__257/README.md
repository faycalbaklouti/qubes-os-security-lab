# QubesOS/qubes-core-qrexec#257: retry with default buffers when 1 MiB vchan buffers cannot be allocated

PR head: `3f4e0451`. Tested code: the PR commit applied to `v4.3.15` (lab commit `ea631b1e`, `git patch-id` identical to the PR commit), built as `qubes-core-qrexec-vm-4.3.15-1.fc44.l3pr257` (see `BUILD.md`).

Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, qube kernel 6.18.64-1.qubes.fc41, template `fedora-44-xfce`, dom0 qrexec 4.3.15 (stock, unchanged). Date: 2026-12-12.

KSM: off (dom0 `/sys/kernel/mm/ksm/run` = 0 during the runs; Xen does not merge guest pages).

## What was run

Script `t257.sh`, raw output `run.log`. Callers `e2e-l3-cstock` (stock agent) and `e2e-l3-c257` (PR build), target `e2e-l3-b` (stock) with a service `test.L3Hold` that sleeps 40 s and prints its host name. In each caller:

```
echo 1024 > /sys/module/xen_gntalloc/parameters/limit      # as root, the kernel default without the GUI agent's raise
qrexec-client-vm --buffer-size=1048576 e2e-l3-b test.L3Hold &   # first 1 MiB call stays open
qrexec-client-vm --buffer-size=1048576 e2e-l3-b test.L3Hold     # second 1 MiB call
```

## Result

| Second concurrent 1 MiB call at gntalloc limit 1024 | Stock 4.3.15 | PR |
|---|---|---|
| Exit code | 1, immediately | 0, after the service's 40 s |
| Output | `gntshr: error: ioctl failed: No space left on device` then `Data vchan connection failed` | the same gntshr error, then `Cannot create a data vchan with 1048576-byte buffers, retrying with 65536 bytes` and the service output `service-ran-in-e2e-l3-b` |

Regression (limit back to 65536): three default-size calls (1 MB through `wc -c`) and one 1 MiB-buffer call (50 MB through `wc -c`) returned the right byte counts with exit 0 in both callers.

Not covered: the PR body also says the stock target agent waits 119 s after the failed call. This run did not measure the target side.
