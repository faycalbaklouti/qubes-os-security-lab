# qubes-core-qrexec#257, earlier head `3f4e0451`: retry with default buffers when 1 MiB vchan buffers cannot be allocated

The stock qrexec client fails at once when a qube cannot allocate 1 MiB vchan buffers for a second concurrent call. With head `3f4e0451` of [the pull request](https://github.com/QubesOS/qubes-core-qrexec/pull/257), it retries with the default buffer size, and the call succeeds. The test ran on bare-metal Qubes OS 4.3.2.

[QubesOS/qubes-core-qrexec#257](https://github.com/QubesOS/qubes-core-qrexec/pull/257) is open on 18 December 2026. It was revised on 16 December 2026 to head `c80c53b5`, with the retry and its tests in separate commits. The [record of that revision](../QubesOS__qubes-core-qrexec__257-v3/README.md), which the PR description links, says that the retry code is the same as in the commit tested here. Only the usage line and the manpage were narrowed since.

## Result

Second concurrent 1 MiB call, gntalloc limit 1024:

| | Stock 4.3.15 | PR |
|---|---|---|
| Exit code | **1, immediately** | 0, when the service ends after 40 s |
| Output | the error, no retry | the same error, a retry with 65536-byte buffers, then the service output |

Stock prints `gntshr: error: ioctl failed: No space left on device`, then `Data vchan connection failed`. The PR build prints the same gntshr error, then `Cannot create a data vchan with 1048576-byte buffers, retrying with 65536 bytes`. The service output is `service-ran-in-` followed by the name of the target qube.

Regression, with the limit back at 65536: three default-size calls sent 1 MB through `wc -c`, and one 1 MiB-buffer call sent 50 MB through it. All returned the right byte counts with exit 0 in both callers.

Raw logs: [`run.log`](run.log). [`traces.md`](traces.md) groups the same traces by run in folded blocks.

## What was run

The test script is [`t257.sh`](t257.sh). One caller has the stock agent and one has the PR build. The target is a stock qube with a service `test.L3Hold` that sleeps 40 s and prints its host name. Each caller ran these commands. Replace `<TARGET_QUBE>` with the target qube's name, without angle brackets:

```sh
echo 1024 > /sys/module/xen_gntalloc/parameters/limit      # as root, the kernel default without the GUI agent's raise
qrexec-client-vm --buffer-size=1048576 <TARGET_QUBE> test.L3Hold &   # first 1 MiB call stays open
qrexec-client-vm --buffer-size=1048576 <TARGET_QUBE> test.L3Hold     # second 1 MiB call
```

In the logs the name of the stock caller ends in `-cstock` and that of the PR caller in `-c257`. The name of the target ends in `-b`.

## Versions and builds

- PR head: `3f4e0451`.
- Tested code: the PR commit applied to `v4.3.15`. The build used commit `ea631b1e`, with the same `git patch-id` as the PR commit. It was built as `qubes-core-qrexec-vm-4.3.15-1.fc44.l3pr257` ([`BUILD.md`](BUILD.md)).
- Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, qube kernel 6.18.64-1.qubes.fc41, template `fedora-44-xfce`, dom0 qrexec 4.3.15 (stock, unchanged). Date: 2026-12-12.
- KSM was off: dom0 `/sys/kernel/mm/ksm/run` was 0 during the runs, and Xen does not merge guest pages. The result is an exit code, not a timing or memory figure.

## Not covered

The PR body also says that the stock target agent waits 119 s after the failed call. This run did not measure the target side.

Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
