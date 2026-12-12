# C xenstored: XS_RELEASE leaves a stubdomain-attached guest's connection alive (use-after-free)

When a toolstack sends `XS_RELEASE` for a guest that has a device model stubdomain, C `xenstored` doesn't actually release the guest's connection. The stubdomain keeps a pointer to that connection without holding a reference on it. Two use-after-free bugs in `xenstored` (which runs as root in dom0) follow from this.

## Who can trigger it

On upstream Xen with `xl`/`libxl`, the guest can trigger it itself. It needs an HVM guest with a stubdomain (`device_model_stubdomain_override=1`) and C `xenstored`. The guest calls `SCHEDOP_shutdown(SHUTDOWN_soft_reset)`, which is how kexec and crash kernels start. `xl`'s default `on_soft_reset` is `soft-reset`, and `libxl` sends `XS_RELEASE` for the guest during that soft reset. The guest stays introduced. The following `XS_INTRODUCE` frees a half-read request without clearing the pointer (see [the companion note](xenstored-conn-reset-dangling-in.md)). The guest's next write to its xenstore ring then lands in freed heap memory in dom0.

Qubes OS 4.3 is not known to be affected by the write. Qubes' own `libxl` patches make the soft reset fail before `XS_INTRODUCE`. That was checked earlier by reading the Qubes patches, not by a live test.

## Evidence

The evidence comes from a harness, not a live system. The harness links the real `tools/xenstored/*.c` from xen.git `staging` `fd1959f8f6f5` with ASan/UBSan and mocks only the Xen libraries. It replays the requests that `libxl` sends.

| Harness mode | staging | + this fix |
|---|---|---|
| 1: soft reset with stubdom, guest writes afterwards | heap-use-after-free WRITE in `handle_input()` | pass |
| 3: `XS_RELEASE`, guest dies, stubdomain sends a request | heap-use-after-free READ in `perm_allows_conn()` | pass |
| 4: guest connection gone after `XS_RELEASE` | fail (connection still listed) | pass |

The `libxl` side (steps from the guest's hypercall to `XS_RELEASE` and `XS_INTRODUCE`) comes from reading `libxl_create.c` and `libxl_qmp.c`. An end-to-end soft reset on a real Xen host with a stubdomain was **not** run.

## Fix

`do_release()` now drops the talloc reference of every connection whose `target` is the released domain before it frees the connection. `XS_RELEASE` then behaves the same with and without a stubdomain. The cleanup path for dead domains has handled this case since XSA-233. The bug dates back to `XS_SET_TARGET` (2008), so it is in every supported release.

The fix is patch 1 of the two-patch RFC mailed to xen-devel on 12 December 2026 with security@xenproject.org in Cc ([`<179706346248.2832069.3370258683460011985@proton.me>`](https://lore.kernel.org/all/179706346248.2832069.3370258683460011985@proton.me/)) (13 added lines in `tools/xenstored/domain.c`). It builds with the normal tools flags (debug and non-debug).

## How to verify

Build the [harness](xenstored-harness/) against a xen.git tree and run modes 1, 3 and 4:

```sh
bash build.sh /path/to/xen xs && for m in 1 3 4; do ./xs $m; done
```

On unpatched `staging`, mode 1 and mode 3 stop with `AddressSanitizer: heap-use-after-free`, and mode 4 prints `RESULT: FAIL`. With the fix, all three print `RESULT: PASS`.
