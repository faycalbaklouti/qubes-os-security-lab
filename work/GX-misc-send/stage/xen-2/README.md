# xen/gntalloc: `add_grefs()` error path undercounts `gref_size` and leaks a page (end-to-end test)

Patch: `kits/xen-gntalloc/0001-xen-gntalloc-fix-page-leak-and-gref_size-underflow-i.patch`
(split out of the former `xen` series, patch 2/3; addressed to the Xen maintainers only).

**Result.** On the unpatched kernel every `IOCTL_GNTALLOC_ALLOC_GREF` that fails part way because the grant table is
full lowers the driver's global count of allocated grant references by one too many and leaks one page. In the test
qube six gntalloc grefs were in use, so after the seventh failed request the count wrapped around and from then on
every gntalloc allocation in the qube failed with `ENOSPC`, even a single ref. On the patched kernel 40 failed
requests left the count and the page total unchanged and single-ref requests kept working.

**Impact.** Functional bug, no security impact claimed. It needs the qube's grant table to run out (or
`alloc_page()` to fail) during a gntalloc allocation. In Qubes the device is `crw-rw---- root qubes` and the
default `limit` is 1073741824, and qrexec-agent itself uses gntalloc, but the default grant table on this host is
large (`gnttab_max_frames=2048`), so running it out in normal use is unlikely. The test shrinks the table to make
the failure deterministic.

## Setup

| Item | Value |
|---|---|
| Host | bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), Intel Xeon E-2386G, KSM off, dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da` |
| Guest | throwaway AppVM `e2e-gx-gnt` (template `fedora-44-xfce`), PVH, 2 vCPUs, 1000 MB, `maxmem=0`, no network, GUI off, `kernelopts=page_owner=on` |
| Grant table | 16 frames = 8192 refs (grant table v1), set for this qube only with a per-qube libvirt template override `/etc/qubes/templates/libvirt/xen/by-name/e2e-gx-gnt.xml` (`test/e2e-gx-gnt.xml`), which adds `<controller type='xenbus' maxGrantFrames='16'/>`; removed after the test |
| Unpatched kernel | `7.4.0-rc6-gxnkstock`, torvalds/linux `c7e6e95444f8ce006354c276220cbcf1948d086a` |
| Patched kernel | `7.4.0-rc6-gxnkpatched`, `d6c58c1e348661eaee7801c45b444697946e2ab8` (base + the six GX patches; this one is `d6c58c1e3486`) |
| Config | Qubes kernel config + `CONFIG_DEBUG_VM`, `CONFIG_PAGE_OWNER`, `CONFIG_DEBUG_KMEMLEAK`, `CONFIG_XEN_GRANT_DEV_ALLOC=m`; KASAN off (see `../kernels/` and `../xen-1/README.md`) |

The test plan suggested `gnttab_max_frames=1` on the guest kernel command line. Linux has no such guest parameter
(the guest learns its limit from Xen with `GNTTABOP_query_size`), so the per-domain limit was set through libvirt
instead.

## Test

`test/gntalloc_test.c` (static binary) and `test/run_b.sh` (dom0 driver, run as
`bash run_b.sh <kernel> <label> 10000 40`). Inside the qube, as root:

1. `echo 20000 > /sys/module/xen_gntalloc/parameters/limit` (the Qubes default, 1073741824, is even higher).
2. Each round: `gntalloc_test fail 10000 0` asks for 10000 refs in one `IOCTL_GNTALLOC_ALLOC_GREF` (granted to
   dom0, never mapped). The grant table fills up and the request fails part way with `ENOSPC`. The program then
   opens `/dev/xen/gntalloc` again, asks for 1 ref, maps it, writes and reads it, and frees it.
3. After each round, count the pages that `add_grefs()` took with `alloc_page()` and that are still allocated
   (`/sys/kernel/debug/page_owner` records with `add_grefs` in the stack; slab pages for the `kzalloc()`ed structs
   and grant-list pages from `gnttab_expand()` are not counted).
4. Stop at the first round where the single-ref request is refused, or after 40 rounds.

## Results

| Kernel | Rounds | Big request | Single-ref request afterwards | add_grefs pages still allocated | After the test |
|---|---|---|---|---|---|
| unpatched (`logs/b-nkstock`) | 7 | `ENOSPC` every round | served in rounds 1-6, **REFUSED** in round 7 | 6 -> 13 (+1 per round) | every gntalloc allocation fails (`alloc count=16: FAILED errno=28`) |
| patched (`logs/b-nkpatched`) | 40 | `ENOSPC` every round | served in all 40 rounds | 6 -> 6 | 16-ref cycles work |

The six pages before the test belong to gntalloc grefs that were already in use (page_owner shows them allocated by
`qrexec-agent`). Each failed request undercounts by one, so the count reached zero after six failures and wrapped
on the seventh.

Unpatched (`logs/b-nkstock/run.log`, verbatim):

```
limit=20000
add_grefs pages allocated before: 6
round 1: big alloc count=10000: rc=-1 errno=28 (No space left on device) | single alloc on a new fd: SERVED | add_grefs pages now: 7
round 2: big alloc count=10000: rc=-1 errno=28 (No space left on device) | single alloc on a new fd: SERVED | add_grefs pages now: 8
round 3: big alloc count=10000: rc=-1 errno=28 (No space left on device) | single alloc on a new fd: SERVED | add_grefs pages now: 9
round 4: big alloc count=10000: rc=-1 errno=28 (No space left on device) | single alloc on a new fd: SERVED | add_grefs pages now: 10
round 5: big alloc count=10000: rc=-1 errno=28 (No space left on device) | single alloc on a new fd: SERVED | add_grefs pages now: 11
round 6: big alloc count=10000: rc=-1 errno=28 (No space left on device) | single alloc on a new fd: SERVED | add_grefs pages now: 12
round 7: big alloc count=10000: rc=-1 errno=28 (No space left on device) | single alloc on a new fd: REFUSED | add_grefs pages now: 13
add_grefs pages allocated after (all test fds closed): 13 (delta 7)
RESULT: single-ref requests REFUSED after 7 failed big requests
kmemleak reports: 0
max_grant_frames reached messages: 7
-- after the test: new qrexec call and a gntalloc cycle
qrexec-after-ok
alloc count=16: FAILED errno=28 (No space left on device)
alloc count=16: FAILED errno=28 (No space left on device)
alloc count=16: FAILED errno=28 (No space left on device)
alloc count=16: FAILED errno=28 (No space left on device)
alloc count=16: FAILED errno=28 (No space left on device)
cycle count=16 rounds=5 failures=5
```

Patched (`logs/b-nkpatched/run.log`, verbatim, rounds 4-39 cut here, all identical):

```
limit=20000
add_grefs pages allocated before: 6
round 1: big alloc count=10000: rc=-1 errno=28 (No space left on device) | single alloc on a new fd: SERVED | add_grefs pages now: 6
round 2: big alloc count=10000: rc=-1 errno=28 (No space left on device) | single alloc on a new fd: SERVED | add_grefs pages now: 6
round 3: big alloc count=10000: rc=-1 errno=28 (No space left on device) | single alloc on a new fd: SERVED | add_grefs pages now: 6
round 40: big alloc count=10000: rc=-1 errno=28 (No space left on device) | single alloc on a new fd: SERVED | add_grefs pages now: 6
add_grefs pages allocated after (all test fds closed): 6 (delta 0)
RESULT: single-ref requests still SERVED after 40 failed big requests
kmemleak reports: 0
max_grant_frames reached messages: 40
-- after the test: new qrexec call and a gntalloc cycle
qrexec-after-ok
alloc count=16: OK (first gref 713, mmap/write/read ok)
...
cycle count=16 rounds=5 failures=0
```

The guest kernel log shows the grant table running out, the same on both kernels:

```
xen:grant_table: xen/grant-table: max_grant_frames reached cur=16 extra=1 limit=16 gnttab_free_count=0 req_entries=1
```

## Normal use (both kernels, before the test, same boot)

| Check | Unpatched | Patched |
|---|---|---|
| PVH boot with a 16-frame grant table, `systemctl is-system-running` | `running` | `running` |
| `qvm-run` (qrexec) before and after the test | OK | OK |
| `gntalloc_test cycle 16 20 0`: alloc, mmap, write/read every page, `IOCTL_GNTALLOC_SET_UNMAP_NOTIFY` on every other round, dealloc, close (default limit) | 20/20 OK | 20/20 OK |
| `gntalloc_test cycle 512 4 0` | 4/4 OK | 4/4 OK |
| kernel warnings (`WARNING`, `BUG`, `Oops`) in dmesg and on the console | none | none |

## Not covered, caveats

- Only the grant-failure path was exercised. The `alloc_page()` failure path (same undercount, no page leak) was
  not triggered live.
- kmemleak reported nothing on either kernel; it doesn't track pages from `alloc_page()`, so the leak is shown with
  page_owner instead.
- No remote domain mapped the granted pages; the unmap-notify path ran only with nothing mapped.
- After the count wrapped, qrexec calls into the unpatched qube still worked (qrexec-agent did not need new
  gntalloc grefs for them). Whether anything in a stock Qubes qube breaks once gntalloc is stuck was not tested.
- Earlier runs kept for completeness: `logs/b-nkstock-run1-singlefailure` (one failed request: the count only
  dropped by one because six grefs were in use, so the single request was still served; that run also first
  showed that a "one failure wraps the count" claim only holds when no other gntalloc grefs exist) and
  `logs/*-pagecount-with-slab` (page count that still included slab pages, so it grew on both kernels).

## Files

- `test/gntalloc_test.c`, `test/run_b.sh`, `test/e2e-gx-gnt.xml`
- `logs/b-nk*/run.log` (dom0 driver output, includes the qube's output), `logs/b-nk*/dmesg.txt`,
  `logs/b-nk*/kmemleak.txt`, `logs/b-nk*/page_owner-after.txt`, `logs/b-nk*/console.log` (the qube's Xen console log
  as it stood after that run; it accumulates all earlier boots of the qube, each starting with a `Linux version`
  line naming the kernel)
