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

The fix is patch 2 of the two-patch RFC mailed to xen-devel on 12 December 2026 with security@xenproject.org in Cc ([`<179706346248.2832069.3370258683460011985@proton.me>`](https://lore.kernel.org/all/179706346248.2832069.3370258683460011985@proton.me/)). It is one line.

## How to verify

With the [harness](xenstored-harness/):

```sh
bash build.sh /path/to/xen xs && ./xs 2
```

Unpatched `staging` stops with `AddressSanitizer: heap-use-after-free ... WRITE of size 4` in `handle_input`. With the fix, it prints `RESULT: PASS`.
