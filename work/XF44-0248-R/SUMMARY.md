# Summary — XF44-0248-R (`X44-0248`, `tools/xenstored/core.c:1-1500`)

Fresh redo review of chunk `X44-0248` (`r44`, Xen 4.22.0 + `qubes-vmm-xen` `main` queue, class `G`, 1,500 lines, 59 functions).

## Function Counts (`LEDGER.tsv`)
- Total functions: 59
- Clean: 52
- Lead: 3 (`db_write` 594-658, `write_node_raw` 815-859, `send_event` 1131-1191)
- Unreachable: 4 (`absolute_filename` 142-147, `close_log` 149-154, `reopen_log` 156-169, `set_fd` 459-490)
- Not-built: 0
- `ledger_check.py X44-0248 LEDGER.tsv`: `OK X44-0248 rows=59` (exit 0)
- `LEDGER.times`: 59 entries in source order (`2026-12-21T12:30:25Z` to `2026-12-21T12:45:31Z`)

## Leads by Confidence

### High defect / High trigger under Qubes defaults
1. **`X44-0248R-01`** (`tools/xenstored/core.c:854`, `write_node_raw()` + `db_write()` at `core.c:623-628`): Missing `errno` assignment on `ACC_MEM` hard-quota failure in `db_write()` and `write_node_raw()` causes `do_set_perms()` (`core.c:1867-1868`, after `domain_nbentry_inc()` zeroes `errno = 0` at `domain.c:1057`) and `do_write()` (`core.c:1621-1622`) to return `0` without calling `send_ack()` or `send_error()`, leaving `conn->in != NULL` and aborting dom0 `xenstored` at `assert(conn->in == NULL)` (`core.c:2158`, `SIGABRT`). Same code in `r43` and upstream `QubesOS/xen` `dev-qubes` HEAD (`119f9b8f47`).
2. **`X44-0248R-02`** (`tools/xenstored/core.c:1160`, `send_event()`): Linear `O(N)` duplicate scan over `conn->out_list` runs before `domain_memory_add_chk()` (`core.c:1172`). Under default quotas (`ACC_NODES=1000`, `ACC_TRANSNODES=1024`, `ACC_WATCH=128`, `ACC_MEM=2.5 MiB`), one `XS_TRANSACTION_END` from an unprivileged guest triggers ~128,000 synchronous `send_event()` calls over up to ~109,000 queued entries (~7.8 billion list hops) inside single-threaded `xenstored`, stalling Xenstore host-wide; once the stall exceeds the 20 s event timeout, `check_event_timeout()` flushes the queue so the guest can repeat indefinitely. Same code in `r43` and upstream `dev-qubes` HEAD.

### Medium defect / Unknown trigger under Qubes defaults
3. **`X44-0248R-03`** (`tools/xenstored/core.c:1172`, `send_event()`): Watch-event memory is billed to the watcher's `ACC_MEM` quota (`conn->id`) rather than the modifying domain (`req->pend.ref.domid`), and privileged watchers (`dom0`) have neither memory quota nor watch-event timeout (`core.c:1172,1177`). An unprivileged guest modifying many distinct long-path nodes under a subtree watched by a driver domain (`sys-net`/`sys-usb`) or stubdom can synchronously exhaust the victim's `ACC_MEM` quota in a single transaction commit and drop legitimate watch events (reachability under Qubes defaults depends on whether backend/stubdom watches cover guest-writable subtrees rather than single leaf nodes). Same code in `r43` and upstream `dev-qubes` HEAD.

## Scope Note Verification
`scope.tsv` class `G` and reachability note for `tools/xenstored/core.c` are accurate: Qubes runs C `xenstored` (`qubes-vmm-xen/xen.spec.in`), and 55 of 59 functions in lines 1-1500 are reachable by unprivileged guests via xenbus rings (`absolute_filename`, `close_log`, `reopen_log`, `set_fd` are dom0/startup-only).

## Model Record (from session transcript)
- Full review (source reading, ledger classification, bug-class checklist, duplicate/variant/upstream checks, findings and summary writing): `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; 100% of assistant turns, no refusal fallback).
- Source-only defensive review; no patches, PoC/exploit code, or public submissions were written.
