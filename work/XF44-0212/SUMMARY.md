# Summary — XF44-0212 (Chunk X44-0212, `tools/console/daemon/io.c:1-1498`, tree `r44`)

## Function Counts (`LEDGER.tsv`)
- **Total functions:** 50
- **clean:** 35
- **lead:** 13 (covering 6 distinct leads: 5 new, 1 known duplicate)
- **unreachable:** 0
- **not-built:** 2 (`openpty` and `cfmakeraw`, compiled only under `#ifdef __sun__`)
- **Gate check:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0212 LEDGER.tsv` -> `OK X44-0212 rows=50`

## `scope.tsv` Reachability Check
`scope.tsv` lists `xenconsoled` as reading guest/stubdomain console rings (shared page, guest-controlled indexes). Source verification against `libxl` and `xenstored` identified two additional guest-controlled entry surfaces active under Qubes OS defaults:
1. `/local/domain/<domid>/console/backend-id` is owned by `device->domid` (`libxl_console.c:325`, `libxl_device.c:188-191,245-248`), while `watch_domain()` (`io.c:799`) watches the entire `/local/domain/<domid>/console` subtree (`depth = -1`). Any PVH qube, HVM qube, driver domain, or Linux stubdomain can trigger `handle_xs()` -> `console_create_ring()`.
2. `EVTCHNOP_close(remote_port)` (`xen/common/event_channel.c:780-824`) transitions dom0's `con->local_port` to `ECS_UNBOUND` (`event_channel.c:819`), defeating `console_create_ring()`'s `EVTCHNSTAT_interdomain` fast-return (`io.c:735-742`).

## Leads by Confidence (Defect / Trigger under Qubes Defaults)

### High Defect / High Trigger
1. **`LEAD X44-0212-02` (`tools/console/daemon/io.c:1270`, NEW)** — *defect: high, trigger: high*: Guest triggers `con->event_count >= 30`, then closes `remote_port` and writes `console/backend-id` so `console_create_ring()` fails rebind (`local_port = -1`, `xce_handle = NULL`) without clearing `event_count`. `console_evtchn_unmask()` returns early on `!console_enabled(con)` forever while `maybe_add_console_evtchn_fd()` keeps scheduling the stale past `next_period`, clamping `poll()` timeout to `1` ms (perpetual 1,000 Hz busy-wakeup of dom0 `xenconsoled` until the qube is destroyed, with no dom0 interaction). Also affects `r43` and newest upstream `xen` (`dev-qubes` HEAD `ce17dc6742`).
2. **`LEAD X44-0212-03` (`tools/console/daemon/io.c:1436`, NEW)** — *defect: high, trigger: high (Path A) / low (Path B)*: `handle_io()` continues past the post-poll cleanup loop on `poll()` timeout (`ret <= 0`) or `EINTR`, and `reset_fds()` does not reset per-console `master_pollfd_idx` / `xce_pollfd_idx` to `-1`. When a console's fd is omitted on the next iteration, its stale index aliases another fd's `fds[]` slot. Under Qubes defaults (`discard_overflowed_data = 1`, Path A), guest-controlled `ring_free_bytes() == 0` causes stale `master_pollfd_idx` aliasing, triggering spurious `EAGAIN`/`0`-byte I/O -> `console_handle_broken_tty()` PTY teardown and recreation. Under non-default `--overflow-data=keep` (Path B), stale `xce_pollfd_idx` aliasing calls blocking `xenevtchn_pending()` (`tools/libs/evtchn/linux.c:39,129`), permanently hanging `xenconsoled`. Also affects `r43` and newest upstream `xen`.

### High Defect / Medium Trigger
3. **`LEAD X44-0212-01` (`tools/console/daemon/io.c:1054`, NEW)** — *defect: high, trigger: medium*: Guest closes `remote_port` and writes `console/backend-id`, causing `console_create_ring()` (`io.c:760-765`) to fail `xenevtchn_bind_interdomain()` and leave `con->xce_handle = NULL, con->local_port = -1` while keeping `con->master_fd != -1, con->interface != NULL, dom->is_dead == false`. `maybe_add_console_tty_fd()` still polls `master_fd` for `POLLIN`, and when any dom0 console input arrives (`xl console`, `virsh console`, `qvm-console-dispvm`), `handle_tty_read()` (`io.c:1054`) calls `xenevtchn_notify(NULL, -1)` -> `SIGSEGV` in `tools/libs/evtchn/linux.c:71`, permanently killing dom0 `xenconsoled` (`xenconsoled.service.in` has no `Restart=`). Also affects `r43` and newest upstream `xen`.

### Medium Defect / High Trigger
4. **`LEAD X44-0212-04` (`tools/console/daemon/io.c:799`, NEW)** — *defect: medium, trigger: high*: `watch_domain()` watches `/local/domain/<domid>/console` containing guest-writable `backend-id`, and `handle_xs()` dispatches `dom<domid>` watches to `console_create_ring()` with no rate limiting (bounded only by `xenstored` WRL), causing 3 synchronous XenStore reads + hypercall + `/dev/xen/evtchn` open/ioctl/close churn per write and acting as the entry trigger for `LEAD X44-0212-01` and `LEAD X44-0212-02`. Also affects `r43` and newest upstream `xen`.
5. **`LEAD X44-0212-05` (`tools/console/daemon/io.c:351`, NEW)** — *defect: medium, trigger: high*: Single process-global `static int log_time_guest_needts = 1` (`io.c:73`) is shared across all guest consoles (`buffer_append:351`, `create_console_log:474`), allowing one qube to suppress or inject mid-line timestamps in another qube's dom0 console log under Qubes's `--timestamp=all` default. Also affects `r43` and newest upstream `xen`.
6. **`LEAD X44-0212-06` (`tools/console/daemon/io.c:348`, KNOWN DUPLICATE)** — *defect: medium, trigger: high*: Duplicate of Advisory 60 (`advisories/02-outside-threat-model-worth-fixing/60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md`), `QubesOS/qubes-vmm-xen#230` (closed by `@marmarek` 11 Dec 2026), and `xen-devel` RFC `msg00841.html` — unbounded dom0 console log growth with 23x timestamp amplification, 4,096 unbuffered `write()` syscalls per 2 KiB ring, and `ENOSPC` syslog flood under Qubes `--log=all --timestamp=all`. Do not re-submit.

## Notable Dom0-Only / Non-Security Bugs Noted (Not Leads)
- `xs_gather()` (`io.c:657`): `sscanf(p, fmt, result) == 0` misses `EOF` (`-1`) on empty/whitespace strings, leaving `*result` uninitialized; not guest-reachable because `ring-ref` and `port` are dom0-owned `ro_front`, and already patched on `xen-devel` (Nov 2026).
- `console_create_ring()` (`io.c:771`): `err = errno;` captured after `console_create_tty()` error cleanup (`dolog`/`close`) can clobber `errno` to `0`, marking `XENCONSOLE_CONNECTED` and returning `0` on TTY creation failure (dom0 PTY/xenstore failure only).
- `buffer_advance()` (`io.c:400`): shrinking `realloc(buffer->data, buffer->max_capacity)` lacks a NULL check (latent allocator failure only).
- `create_console_log()` (`io.c:444-445`) and `console_init()` (`io.c:841-842`): missing NULL checks on `xs_get_domain_path()` before `strlen()` and `xspath` leak on `realloc` failure in `console_init:844` (dom0 OOM/xenstored error only).

## Models Used (from Session Transcript)
- Source review, caller/cross-component tracing, bug-class audit, variant analysis, duplicate search, and internal lane reports (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns in session transcript, no refusal fallbacks).
- No fix code, patches, PRs, issues, or user-facing docs were written in this lane.
