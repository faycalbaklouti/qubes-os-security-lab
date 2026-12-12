# QubesOS/qubes-vmm-xen#224: libxenvchan crash when server init fails early

PR head: `dcfefe00` (adds `0630-tools-libs-vchan-initialize-the-structure-before-err.patch` on `main`, which is Xen 4.22). Tested code: the official `xen-4.19.6-7.fc41` source RPM (what Qubes R4.3 dom0 runs) plus that patch file, byte for byte, as `Patch0640` (0630 is taken on the 4.19 branch), rebuilt with `rpmbuild` as `xen-libs-4.19.6-7.fc41.l3pr224`. `rpmbuild.log` shows the patch applied. Stock: the official `xen-libs-4.19.6-7.fc41`. See `BUILD.md`.

Environment: nested Qubes OS 4.3.2 lab (QEMU/KVM; KSM on at L0, which does not matter for a crash test), dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6, Fedora 44 target qube. Date: 2026-12-12. A first attempt on the bare-metal host is in `run-baremetal-attempt.log`: the stock part reproduced the crash, but the PR library was not installed there (rpm refused it on a dependency check, so that log's second half ran the stock library again), and its "normal qvm-run" lines failed because dom0's grant limit was exhausted at that moment by a concurrent test (the qubes-core-qrexec#256 run).

## How the failure is triggered

`qvm-run`-style calls from dom0 run `qrexec-client -d <qube> ...`, which is the vchan server and calls `libxenvchan_server_init()`. To make grant sharing fail for one process only, without changing dom0's global `xen_gntalloc` limit, the test runs `qrexec-client` in a private mount namespace where `/dev/null` is bind-mounted over `/dev/xen/gntalloc`:

```
unshare -m sh -c 'mount --bind /dev/null /dev/xen/gntalloc && MALLOC_PERTURB_=165 qrexec-client -d e2e-l3-b user:true'
```

The gntalloc ioctl then fails with `ENOTTY`; a real exhausted limit fails the same call with `ENOSPC`. Both take the same error path in `init_gnt_srv()`. `MALLOC_PERTURB_=165` fills fresh heap memory with a pattern, as old heap data would in a long-running process.

The swap installs only `xen-libs` (`rpm -Uvh --nodeps`: `python3-xen` and `xen-runtime` require the exact stock release, and the lab build differs only in the dist tag) and reinstalls the stock RPM right after (`rpm -V xen-libs` clean).

## Result

Script `t224b.sh`, raw output `run.log` (nested lab, 3 runs per case):

| `qrexec-client` with grant sharing failing | Stock xen-libs | PR xen-libs |
|---|---|---|
| no `MALLOC_PERTURB_` | exit 125 x3, `Failed to start data vchan server` | exit 125 x3 |
| `MALLOC_PERTURB_=165` | **exit 139 x3 (SIGSEGV, core dumped)** | exit 125 x3, clean failure |

The bare-metal attempt (`run-baremetal-attempt.log`) shows the same stock result: exit 125 without and exit 139 (SIGSEGV) with `MALLOC_PERTURB_=165`.

Regression (normal dom0 -> qube calls through the swapped library, before and after the failing calls):

| | Stock | PR |
|---|---|---|
| `qvm-run ... 'echo ok'` x3, then 5 MB through `wc -c` | 3/3 ok, 5000000 | 2/3 ok, 5000000; the first call right after the library swap hit qrexec's `vchan connection timeout` |
| the same after the 6 failing calls | 3/3 ok, 5000000 | 3/3 ok, 5000000 |

The one timeout happened in a nested lab where qube boots took about 10 minutes and other qrexec calls also timed out; the success path of `libxenvchan_server_init()` only changes from `malloc()` to `calloc()`, and the 5 MB transfer through the PR library worked twice. A longer regression series (10 calls per library) was started twice but the lab's test qube stopped booting (`systemd[1]: Freezing execution`), so it has no result.

Not covered: the scenario from the PR text (a second 1 MiB qrexec call when a qube hits its gntalloc limit) was not run in dom0; the namespace trick reaches the same failing call without touching the shared host's global limit. Guest qubes use Fedora's or Debian's own xen-libs, which this dom0 patch does not change.
