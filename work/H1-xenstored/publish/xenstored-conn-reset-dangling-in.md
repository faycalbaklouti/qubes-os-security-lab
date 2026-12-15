# C xenstored: domain_conn_reset() leaves conn->in pointing at freed memory

When a domain is introduced again with `XS_INTRODUCE` while it is still introduced, C `xenstored` frees the request it was reading from that domain but keeps the pointer. If the domain had sent part of a request, its next bytes are copied into the freed buffer.

## Who can trigger it

`XS_INTRODUCE` is privileged, so on its own this needs the toolstack to re-introduce a live domain. Upstream `libxl` doesn't normally do that. The exception is the soft reset of an HVM guest with a stubdomain, where a second bug leaves the guest introduced. See [the companion note](xenstored-release-stubdom-reference.md). Through that path, the guest can trigger it.

## Evidence

The evidence comes from a harness (real `tools/xenstored/*.c` from xen.git `staging` `fd1959f8f6f5`, ASan/UBSan, Xen libraries mocked), not from a live system.

| Harness mode | staging | + this fix |
|---|---|---|
| 1: soft reset with stubdom, guest writes afterwards | heap-use-after-free WRITE in `handle_input()` | pass |
| 2: dom0 re-introduces a live domain with a half-read request | heap-use-after-free WRITE in `handle_input()` | pass |

## Fix

Set `conn->in = NULL` after `talloc_free(conn->in)` in `domain_conn_reset()`, as `ignore_connection()` already does. The bug came in with commit `cc0612464896` (Xen 4.9).

The fix is patch 2 of the RFC kit `kits/01-xenstored-release-stubdom-uaf/`. It is one line.

## How to verify

```sh
bash build.sh /path/to/xen xs && ./xs 2
```

Unpatched `staging` stops with `AddressSanitizer: heap-use-after-free ... WRITE of size 4` in `handle_input`. With the fix, it prints `RESULT: PASS`.
