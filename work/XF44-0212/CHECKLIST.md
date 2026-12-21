# Bug-Class Checklist — X44-0212 (`tools/console/daemon/io.c:1-1498`, tree `r44`)

Scope note check against `scope.tsv`:
- `scope.tsv` describes `tools/console/daemon/io.c` as: `xenconsoled: reads each qube's and stub domain's console ring (shared page, guest-controlled indexes)`.
- Code verification shows two additional guest-controlled inputs under Qubes OS defaults that `scope.tsv` omits:
  1. Guest writes to `/local/domain/<domid>/console/backend-id`, which `libxl__device_console_add()` (`tools/libs/light/libxl_console.c:325`) places in `fents` and `libxl__device_generic_add()` (`tools/libs/light/libxl_device.c:188-191,245-248`) owns by `device->domid` (`frontend_perms`). Because `watch_domain()` (`io.c:799`) registers a subtree watch (`depth = -1`) on `/local/domain/<domid>/console`, any PVH qube, HVM qube, driver domain, or Linux stubdomain (`libxl_dm.c:2312-2336,2373`) can trigger `handle_xs()` -> `console_create_ring()` at will.
  2. Guest event-channel teardown via `EVTCHNOP_close(remote_port)` (`xen/common/event_channel.c:780-824`), which transitions dom0's bound `con->local_port` from `ECS_INTERDOMAIN` to `ECS_UNBOUND` (`event_channel.c:819`), defeating the `status.status == EVTCHNSTAT_interdomain` fast-return in `console_create_ring()` (`io.c:735-742`).

## a. Sizes, counts and indices from a guest
Checked across the entire file:
- `buffer_append()` (`io.c:316-322,333-335`): `XENCONS_RING_IDX` (`uint32_t`) `cons` and `prod` are read once before `xen_mb()`; `size = prod - cons` uses unsigned 32-bit modular arithmetic and rejects `size == 0 || size > sizeof(intf->out)` (2048). Loop `while (cons != prod)` executes exactly `size` iterations and indexes `intf->out` via `MASK_XENCONS_IDX(cons++, intf->out)` (`& 2047`).
- `buffer_append()` (`io.c:324-331,364-384`): `buffer->capacity - buffer->size` maintains invariant `capacity >= size`. `discard_overflowed_data` (enabled by default in Qubes) discards `max_capacity / 2` bytes when `size > 5 * max_capacity / 4`. Note that if `max_capacity == 0` or `max_capacity < 4096` (specifically `max_capacity / 2 < size`), `buffer->size` would grow unboundedly until `realloc` OOM (`exit(ENOMEM)`), and `5 * max_capacity` has no overflow check; under libxl/Qubes defaults, `limit` is written to `ro_front` as `LIBXL_XENCONSOLE_LIMIT` (`1048576`, `libxl_console.c:328-329`, `libxl_internal.h:106`), read-only to the guest, so not guest-controllable.
- `ring_free_bytes()` (`io.c:997-1005`): snapshots `in_cons` and `in_prod` before `xen_mb()`, rejects `space > sizeof(intf->in)` (1024), returns `1024 - space` in `[0, 1024]`.
- `handle_tty_read()` (`io.c:1031-1036,1047-1051`): clamps `len <= sizeof(msg)` (80); indexes `intf->in` via `MASK_XENCONS_IDX(prod++, intf->in)` (`& 1023`).
- `do_replace_escape()` (`io.c:229-239`) and `write_all()` (`io.c:241-266`): `this_round` clamped to `<= sizeof(buf_replaced)` (1024) before passing to `int len`; `ret` checked `<= 0` before `len -= ret`.
- `write_with_timestamp()` (`io.c:275-294`): computes `const char *last_byte = data + sz - 1` without guarding `sz == 0` (latent UB if `sz == 0`; verified all four callers at `io.c:348,423,472,1186` guarantee `sz > 0`).
- `console_create_ring()` (`io.c:681,686,721`): `ring_ref` is signed `int` parsed with `"%u"` and assigned to `xen_pfn_t pfn` (sign-extension if bit 31 set, and collision with `-1` sentinel in `console_unmap_interface:671`); `ring-ref` is in dom0-owned `ro_front`, not guest-controlled.
- `watch_domain()` (`io.c:793,797`): `domid_str[3 + MAX_STRLEN(dom->domid)]` is 14 bytes, sufficient for `"dom" + UINT32_MAX + '\0'`.
- `set_fds()` (`io.c:1229-1246`): `ROUNDUP(nr_fds + 1, 1U << 8)` grows `fds` cleanly; `nr_fds` bounded by `DOMID_FIRST_RESERVED * 2 + 2`.
- `handle_io()` (`io.c:1397-1400`): `(int)duration` cast of `next_timeout - now`; `duration <= 0` clamped to `1`, `duration` bounded above by `RATE_LIMIT_PERIOD` (200 ms) unless `CLOCK_MONOTONIC` jumped backwards.
- Leads produced: `LEAD X44-0212-02` (stale past `next_period` clamped to `1` ms), `LEAD X44-0212-06` (23x byte expansion in `write_with_timestamp`).

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
Checked across the entire file:
- `xenconsoled` is a dom0 user-space daemon, not hypervisor kernel code; Xen's `array_index_nospec()` / `evaluate_nospec()` helpers are not used in `tools/console/daemon/`.
- Guest-controlled ring indices (`cons`, `prod` in `buffer_append:334-335` and `handle_tty_read:1049`) are bitmask-bounded via `MASK_XENCONS_IDX` (`& 2047` / `& 1023`) into the guest's own shared console page (`intf->out`, `intf->in`), not into dom0-secret arrays.
- `fds[con->xce_pollfd_idx]` (`io.c:1131-1134`) and `fds[con->master_pollfd_idx]` (`io.c:1305-1312`) are indexed by dom0-assigned pollfd indices, not raw guest integers (though stale indices can alias other `fds[]` slots; covered in class d).
- Leads produced: none.

## c. Guest memory double fetch / unchecked guest handles
Checked all accesses to the shared page `struct xencons_interface *intf`:
- `buffer_append()` (`io.c:316-322,333-339`): reads `intf->out_cons` and `intf->out_prod` once into local variables before `xen_mb()` (`asm volatile ("lock addl $0, -32(%%rsp)" ::: "memory")` on x86-64, full hardware and compiler barrier), validates `size = prod - cons`, copies each byte of `intf->out[...]` once into dom0 heap `buffer->data`, executes `xen_mb()`, and updates `intf->out_cons`. Log writes (`write_with_timestamp` / `write_all`) and `handle_tty_write()` read from the private dom0 heap copy `buffer->data`, never from `intf->out`.
- `ring_free_bytes()` (`io.c:997-1005`) and `handle_tty_read()` (`io.c:1031,1047-1053`): `intf->in_prod` is fetched twice (once in `ring_free_bytes`, once at `io.c:1047`). However, `len` is bounded to `<= sizeof(msg)` (80) bytes read into stack `msg[]`, and writes into `intf->in` use `MASK_XENCONS_IDX(prod++, intf->in)`, so concurrent guest modification of `in_prod` can only overwrite bytes inside the guest's own `intf->in[0..1023]` ring, never dom0 memory.
- `console_create_ring()` (`io.c:786`): writes single byte `XENCONSOLE_CONNECTED` to `con->interface->connection`.
- Leads produced: none.

## d. Locking, races, teardown, stale state, use after free
Checked event-loop ordering, signal handling, domain teardown, and handle/index lifetimes:
- `xenconsoled` is single-threaded (`handle_io()`), with one signal handler `handle_hup()` (`main.c:44-47`) setting non-volatile `int log_reload = 1` (reloaded after `poll()` external call at `io.c:1405`).
- Domain list teardown (`handle_io:1451-1464`): uses safe next-pointer `n = d->next` before `cleanup_domain(d)` -> `remove_domain(d)`. Every path that sets `d->is_dead = true` (`shutdown_domain` via `handle_xs` -> `enum_domains`, `handle_console_tty`, or `last_seen != enum_pass`) reaches `if (d->is_dead) cleanup_domain(d)` at `io.c:1462-1463` before the next loop iteration, preventing dead domains from reaching `console_evtchn_unmask` or `handle_log_reload`.
- **Stale `master_fd` + NULL `xce_handle` state after `console_create_ring()` failure (`io.c:744-765,1054,1286-1300`)**: Guest closes `remote_port` and writes `console/backend-id`; `console_create_ring()` fails `xenevtchn_bind_interdomain()` and sets `con->xce_handle = NULL, con->local_port = -1`, while leaving `con->master_fd != -1`, `con->interface != NULL`, and `dom->is_dead == false`. `maybe_add_console_tty_fd()` keeps polling `master_fd` for `POLLIN`, and `handle_tty_read()` (`io.c:1054`) calls `xenevtchn_notify(NULL, -1)` -> `SIGSEGV` in `tools/libs/evtchn/linux.c:71`.
- **Stale `event_count` + `next_period` after `console_create_ring()` failure (`io.c:744-765,1084,1270-1274,1396-1403`)**: Guest reaches `event_count == 30`, then triggers `console_create_ring()` failure setting `local_port = -1`; `console_evtchn_unmask()` returns early on `!console_enabled(con)` forever while `maybe_add_console_evtchn_fd()` keeps scheduling the stale past `next_period`, clamping `poll_timeout` to `1` ms permanently.
- **Stale `master_pollfd_idx` / `xce_pollfd_idx` across `poll()` timeouts and `EINTR` (`io.c:1259-1264,1266-1300,1418,1436-1437`)**: `handle_io()` continues past the post-poll cleanup loop when `ret <= 0` (`timeout` or `EINTR`), and `reset_fds()` does not clear per-console `master_pollfd_idx` or `xce_pollfd_idx` to `-1`. If a console's fd is omitted on the next iteration (`ring_free_bytes == 0 && buffer_empty` under Qubes defaults; `buffer_available == false` under `--overflow-data=keep`), the stale index aliases another fd's `fds[]` slot. (Also checked same-iteration `handle_xs()` -> `console_create_ring()` reopen before `handle_console_ring()`: `xen/common/event_channel.c:457` conservatively sets pending on `evtchn_bind_interdomain`, so same-iteration reopen does not block indefinitely, whereas `--overflow-data=keep` stale `xce_pollfd_idx` aliasing does block permanently in `xenevtchn_pending()`.)
- **Cross-domain shared `log_time_guest_needts` (`io.c:73,351,474`)**: Single static variable shared by all guest consoles instead of per-console state.
- Leads produced: `LEAD X44-0212-01`, `LEAD X44-0212-02`, `LEAD X44-0212-03`, `LEAD X44-0212-05`.

## e. Reference counts and resource leaks
Checked mapping, event channel, fd, watch, and memory lifecycles:
- Grant/foreign console interface mapping (`console_create_ring:710-732`, `console_unmap_interface:667-677`, `shutdown_domain:954`): unmapped cleanly on remap or shutdown; `con->interface` retained across `xenevtchn` failure and unmapped at `shutdown_domain`.
- Event channel handles (`console_create_ring:746-777`, `console_close_evtchn:942-948`, `handle_io:1475-1478`): closed on rebind, error, and shutdown without leaks.
- PTY descriptors (`console_create_tty:572-629`, `console_close_tty:485-496`, `cleanup_domain:935`): opened/closed as a pair, closed on all error paths and teardown.
- Log fds and heap allocations (`console_cleanup:919-931`, `console_open_log:1203-1205`, `create_domain:888-891`): properly freed/closed on teardown. Minor non-guest-triggerable leaks on dom0 OOM/error paths: `console_init:844` leaks `xspath` if `realloc` fails; `xs_gather:650-661` would leak earlier `fmt == NULL` strings if a later tuple failed (not triggered by its sole caller at `io.c:685`); `handle_io` exit path (`io.c:1467-1488`) omits freeing `dom_head` right before process exit.
- Leads produced: none.

## f. Error paths leaving state half-updated
Checked every error branch in `io.c`:
- `console_create_ring()` (`io.c:744-765`): on `xenevtchn_open` or `xenevtchn_bind_interdomain` failure, clears `xce_handle = NULL, local_port = -1, remote_port = -1`, but leaves `master_fd != -1`, `event_count` untouched, and `xce_pollfd_idx` untouched (drives `LEAD X44-0212-01` and `LEAD X44-0212-02`).
- `console_create_ring()` (`io.c:770-777`): after `console_create_tty(con)` fails, `err = errno;` reads `errno` after `console_create_tty` called `dolog()`/`syslog()`/`console_close_tty()`, which can overwrite `errno` to `0`, causing `io.c:785-786` to mark `XENCONSOLE_CONNECTED` and return `0` on failure (dom0 PTY exhaustion / xenstore failure only, not directly guest-triggered).
- `buffer_advance()` (`io.c:400-401`): `buffer->data = realloc(buffer->data, buffer->max_capacity);` has no NULL check before setting `buffer->capacity = buffer->max_capacity` (latent on allocator failure during shrink; not guest-triggerable on Linux glibc).
- `xs_gather()` (`io.c:657`): `if (sscanf(p, fmt, result) == 0)` misses `EOF` (`-1`) on empty/whitespace XenStore values, returning `0` with `*result` uninitialized (`ring-ref` and `port` are dom0-owned `ro_front`, so not guest-triggerable; already patched upstream on `xen-devel` Nov 2026).
- `console_close_evtchn()` (`io.c:942-948`): sets `xce_handle = NULL` without resetting `local_port = -1` or `remote_port = -1` (masked by `handle_io:1462-1463` removing `d->is_dead` domains before the next iteration).
- `handle_console_tty()` (`io.c:1309-1314`): if both `POLLIN` and `POLLOUT` are set and `handle_tty_read()` closes and fails to recreate `master_fd` (`-1`), `handle_tty_write()` still runs on `-1` (fails `EBADF` and retries `console_handle_broken_tty`, benign).
- Leads produced: `LEAD X44-0212-01`, `LEAD X44-0212-02`.

## g. Continuations, preemption, and unbounded work / DoS
Checked all loops and rate-limiting paths in `handle_io()` and handlers:
- `handle_ring_read()` (`io.c:1118-1123`) rate-limits guest console ring events to `RATE_LIMIT_ALLOWANCE = 30` per `RATE_LIMIT_PERIOD = 200` ms (150 events/s, up to 300 KiB/s raw ring bytes).
- **Unthrottled XenStore watch flood (`watch_domain:799`, `handle_xs:1154-1160`, `console_create_ring:679-767`)**: No rate limit on `dom<domid>` watch events triggered by guest writes to `/local/domain/<domid>/console/backend-id` (bounded only by `xenstored`'s shared `WRL_RATE = 200`, `WRL_GBURST = 1000`, `WRL_DBURST = 10`). Each event causes 3 synchronous XenStore reads + 1 `xc_evtchn_status` hypercall (plus `open`/`ioctl`/`close` on `/dev/xen/evtchn` if `remote_port` was closed) in single-threaded `xenconsoled`.
- **Perpetual 1 ms `poll()` wakeup loop (`maybe_add_console_evtchn_fd:1270-1274`, `console_evtchn_unmask:1084`, `handle_io:1396-1403`)**: Permanent 1,000 Hz busy-wakeup of dom0 `xenconsoled` until the attacking qube is destroyed.
- **Blocking `xenevtchn_pending()` permanent hang (`handle_ring_read:1108`, `tools/libs/evtchn/linux.c:39,129`)**: `/dev/xen/evtchn` is opened without `O_NONBLOCK`; under `--overflow-data=keep`, stale `xce_pollfd_idx` aliasing triggers a permanent hang of single-threaded `xenconsoled`.
- **Unbounded dom0 log writes with 23x amplification and `ENOSPC` syslog flood (`buffer_append:345-362`, `write_with_timestamp:268-297`)**: Under Qubes's `--log=all --timestamp=all --replace-escape` defaults, each 2 KiB newline-filled ring batch triggers 4,096 unbuffered `write(2)` syscalls and 47,104 bytes written to `/var/log/xen/console/guest-<name>.log` (~6.74 MiB/s per qube) with no per-file cap (known duplicate of Advisory 60 / `qubes-vmm-xen#230`).
- `handle_hv_logs()` (`io.c:1176-1194`): drains Xen hypervisor console ring (`xc_readconsolering`), bounded by Xen's finite `conring` and `guest_printk` rate limiting.
- Leads produced: `LEAD X44-0212-02`, `LEAD X44-0212-03`, `LEAD X44-0212-04`, `LEAD X44-0212-06`.

## h. `ASSERT()` / `assert()`, `BUG()`, `exit()`, and crash paths
Checked every `assert()`, `exit()`, and unchecked pointer dereference:
- `console_create_tty()` (`io.c:569-570`): `assert(con->slave_fd == -1); assert(con->master_fd == -1);` — callers (`console_create_ring:769` checks `master_fd == -1`; `console_handle_broken_tty:1010` calls `console_close_tty`) maintain the invariant that `master_fd` and `slave_fd` are always `-1` together.
- `openpty()` (`io.c:533`): `assert(name == NULL);` — inside `#ifdef __sun__`, not built on Linux.
- `handle_tty_read()` (`io.c:1054`): unchecked `con->xce_handle` passed to `xenevtchn_notify()`, dereferencing `xce->fd` (`tools/libs/evtchn/linux.c:71`) -> guest-triggerable `SIGSEGV` crashing dom0 `xenconsoled` (`xenconsoled.service.in` has no `Restart=` directive).
- `buffer_append()` (`io.c:329`) and `create_domain()` (`io.c:871`): `exit(ENOMEM)` on allocation failure; guest buffer is capped by dom0-owned `LIBXL_XENCONSOLE_LIMIT` (`1 MiB`) under `discard_overflowed_data = 1`.
- `create_console_log()` (`io.c:444-445`) and `console_init()` (`io.c:841-842`): missing NULL check on `xs_get_domain_path()` return before `strlen()` (dom0 OOM / `xenstored` failure only, not guest-triggerable).
- Leads produced: `LEAD X44-0212-01`.

## i. Uninitialized data copied to a guest
Checked all data written to guest-accessible memory or XenStore:
- `handle_tty_read()` (`io.c:1038,1048-1051`): writes only `len` bytes returned by `read(con->master_fd, msg, len)` into `intf->in[]`.
- `console_create_ring()` (`io.c:786`): writes constant 1-byte `XENCONSOLE_CONNECTED` to `con->interface->connection`.
- `console_create_tty()` (`io.c:618`): writes NUL-terminated `ptsname()` string (`strlen(slave)`) to XenStore `console/tty`.
- No uninitialized stack or heap bytes are exposed to guests.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
Checked architecture, domain-type, and ABI details:
- `xenconsoled` runs as a 64-bit x86-64 binary in dom0; `struct xencons_interface` uses fixed-width `uint32_t` (`XENCONS_RING_IDX`) and `uint8_t`, identical for 32-bit and 64-bit PV, PVH, and HVM guests.
- Checked domain creation paths in `libxl`: PV/PVH (`libxl_create.c:1912-1915`), HVM (`libxl_create.c:1870-1873`), and Qubes Linux stubdomains (`libxl_dm.c:2312-2336,2373`, where Qubes patch `0616` sets `num_console = 1` so `console[0]` uses `LIBXL__CONSOLE_BACKEND_XENCONSOLED`) all invoke `libxl__device_console_add()` with `devid = 0` and `backend_domid = 0` (`state->console_domid = 0` at `libxl_dom.c:368`). All three domain types in the Qubes threat model (PVH qube, HVM qube, driver domain, Linux stubdomain) therefore reach `xenconsoled` identically and all have guest-writable `/local/domain/<domid>/console/backend-id`.
- `#if defined(CONFIG_ARM)` (`io.c:129-137`) adds a second console type `/vuart/0` on ARM only; on x86 Qubes builds, `NUM_CONSOLE_TYPE == 1`.
- `#ifdef __sun__` (`io.c:498-556`) `openpty()` and `cfmakeraw()` are not built on Linux.
- Leads produced: none specific to 32-bit compat; PVH/HVM/stubdom reachability documented in `LEAD X44-0212-01`..`06`.

## k. XSM and privilege separation (stub domains and driver domains)
Checked trust boundaries and XenStore/event-channel access control:
- `xenconsoled` runs as root in dom0 and relies on `xenstored` node permissions set by `libxl` to isolate guest-writable paths from dom0-owned configuration.
- `libxl__domain_make()` (`libxl_create.c:859-872`) sets `/local/domain/<domid>` (`roperm`, so `/name` is RO to the guest); `libxl__device_generic_add()` (`libxl_device.c:232-254`) sets `/local/domain/<domid>/console` and `ro_fents` (`limit`, `type`, `output`, `tty`, `port`, `ring-ref`) to `ro_frontend_perms` (owned by dom0, RO to the guest), **except** `libxl_console.c:325` puts `backend-id` in `front` (`fents`), which gets `frontend_perms` (owned by `device->domid`, writable by the guest).
- In Xen (`xen/common/event_channel.c:717,780-824`), any unprivileged domain can close its own interdomain console event channel (`EVTCHNOP_close(remote_port)`), transitioning dom0's `con->local_port` to `ECS_UNBOUND`.
- Neither XSM (off by default in Qubes; dummy policy) nor `xenstored` prevents an unprivileged PVH/HVM qube, driver domain, or stubdomain from combining `EVTCHNOP_close` with writes to `/local/domain/<domid>/console/backend-id`.
- Leads produced: `LEAD X44-0212-01`, `LEAD X44-0212-02`, `LEAD X44-0212-04`.

## l. Chunk XSA history and regression check
Checked `xsa-history.tsv` and related historical console XSAs:
- `xsa-history.tsv` lists no XSAs whose fixes directly modified `tools/console/daemon/io.c`, `main.c`, or `utils.c`.
- Historical Xen console/xenconsoled hardening (XSA-175 noted in `libxl_console.c:647` regarding console frontend permissions; XSA-57 / rate-limiting in `io.c:59-61,1080-1124`) locked down `console/{limit,type,output,tty,port,ring-ref}` into `ro_front` and rate-limited console ring event channels, but left two gaps of the exact same classes:
  1. `console/backend-id` remained in guest-writable `front` (`libxl_console.c:325`), letting guests fire `watch_domain()`'s watch on `/local/domain/<domid>/console` without rate limiting (`LEAD X44-0212-04`) and re-enter `console_create_ring()` into broken half-updated states (`LEAD X44-0212-01`, `LEAD X44-0212-02`).
  2. Console ring rate limiting (`30` events / `200 ms`) did not cap dom0 log file size or timestamp expansion (`LEAD X44-0212-06`, already reported in Advisory 60 / `qubes-vmm-xen#230`).
- Leads produced: `LEAD X44-0212-01`, `LEAD X44-0212-02`, `LEAD X44-0212-04`, `LEAD X44-0212-06`.
