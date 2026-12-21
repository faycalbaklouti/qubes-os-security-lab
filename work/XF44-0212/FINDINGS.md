# Findings — X44-0212 (`tools/console/daemon/io.c`, tree `r44`)

Scope note check (`scope.tsv` vs code):
`scope.tsv` describes `tools/console/daemon/io.c` as reading each qube's and stub domain's console ring shared page. Code inspection shows two additional guest-controlled paths under Qubes OS defaults:
1. `/local/domain/<domid>/console/backend-id` is placed in `front` (`fents`) by `libxl__device_console_add()` (`tools/libs/light/libxl_console.c:325`) and assigned `frontend_perms` (owned by `device->domid`) by `libxl__device_generic_add()` (`tools/libs/light/libxl_device.c:188-191,245-248`), while `watch_domain()` (`tools/console/daemon/io.c:799`) registers a subtree watch (`depth = -1`) on `/local/domain/<domid>/console`. Writing `console/backend-id` lets any PVH qube, HVM qube, driver domain, or Linux stubdomain invoke `handle_xs()` -> `console_create_ring()`.
2. `EVTCHNOP_close(remote_port)` (`xen/common/event_channel.c:780-824`) transitions dom0's bound `con->local_port` from `ECS_INTERDOMAIN` to `ECS_UNBOUND` (`event_channel.c:819`), causing `console_create_ring()` (`io.c:735-742`) to tear down and rebind `con->xce_handle`.

---

## LEAD X44-0212-01 | tools/console/daemon/io.c:1054 | Guest-triggerable NULL `con->xce_handle` dereference in `handle_tty_read()` crashing dom0 `xenconsoled`

- **Path from attacker to line:**
  1. Domain setup: `libxl__device_console_add()` (`tools/libs/light/libxl_console.c:325,343-357`) and `libxl__device_generic_add()` (`tools/libs/light/libxl_device.c:26-28,188-191,245-248`) give `device->domid` ownership of `/local/domain/<domid>/console/backend-id` for PVH/PV (`libxl_create.c:1912-1915`), HVM (`libxl_create.c:1870-1873`), and Linux stubdomains (`libxl_dm.c:2312-2336,2373`).
  2. Initial connect: `handle_io()` (`io.c:1362,1446`) -> `enum_domains()` (`io.c:985`) -> `create_domain()` (`io.c:879`) -> `watch_domain()` (`io.c:799-801`) watches `/local/domain/<domid>/console` and calls `console_create_ring()` (`io.c:679`), establishing `con->interface != NULL`, `con->xce_handle != NULL`, `con->local_port >= 0`, `con->remote_port >= 0`, and `con->master_fd != -1` (`console_create_tty()` at `io.c:770`).
  3. Guest closes its console event channel via hypercall `EVTCHNOP_close(remote_port)` -> `evtchn_close()` (`xen/common/event_channel.c:704,780-824`), freeing the guest port (`ECS_FREE`) and setting dom0's `con->local_port` state to `ECS_UNBOUND` (`event_channel.c:819`).
  4. Guest writes to `/local/domain/<domid>/console/backend-id` -> `xenstored` `fire_watches()` (`tools/xenstored/watch.c:48-60,159-162`) notifies `xenconsoled` -> `handle_io()` (`io.c:1446`) -> `handle_xs()` (`io.c:1154-1159`) -> `console_iter_int_arg1()` (`io.c:200`) -> `console_create_ring()` (`io.c:679`).
  5. Inside `console_create_ring()` (`io.c:735-765`), `xc_evtchn_status()` reports `EVTCHNSTAT_unbound` (`!= EVTCHNSTAT_interdomain`), so `con->xce_handle` is closed (`io.c:747`), reopened (`io.c:751`), and `xenevtchn_bind_interdomain()` (`io.c:757`) fails with `-EINVAL` (`event_channel.c:430`) because the guest's `remote_port` is `ECS_FREE`. Lines `760-765` close `con->xce_handle` and set `con->xce_handle = NULL`, `con->local_port = -1`, `con->remote_port = -1`, while leaving `con->master_fd != -1`, `con->interface != NULL`, and `dom->is_dead == false`.
  6. On the next iteration, `handle_io()` (`io.c:1391`) -> `maybe_add_console_tty_fd()` (`io.c:1286-1299`) sees `con->master_fd != -1` and `!con->d->is_dead && ring_free_bytes(con)` and polls `con->master_fd` for `POLLIN|POLLPRI` without checking `con->xce_handle != NULL`.
  7. When input arrives on the console PTY slave, `handle_io()` (`io.c:1457`) -> `handle_console_tty()` (`io.c:1309-1311`) -> `handle_tty_read()` (`io.c:1019-1054`) reads the bytes into `intf->in[]` and calls `xenevtchn_notify(con->xce_handle, con->local_port)` at `io.c:1054` with `con->xce_handle == NULL` -> `tools/libs/evtchn/linux.c:71` dereferences `xce->fd` (`SIGSEGV`).

- **What the attacker controls and what goes wrong:**
  The guest controls its own console event channel (`EVTCHNOP_close(remote_port)`), writes to `/local/domain/<domid>/console/backend-id`, and ensures `ring_free_bytes(con) > 0` via `intf->in_cons`/`intf->in_prod`. Neither `maybe_add_console_tty_fd()` nor `handle_tty_read()` checks `con->xce_handle != NULL` (or `console_enabled(con)`), and `console_create_ring()` does not close `con->master_fd` or block PTY reads when rebinding fails:
  ```c
  /* tools/console/daemon/io.c:735-765 */
  if (remote_port == con->remote_port) {
      xc_evtchn_status_t status = {
          .dom = DOMID_SELF,
          .port = con->local_port };
      if ((xc_evtchn_status(xc, &status) == 0) &&
          (status.status == EVTCHNSTAT_interdomain))
          goto out;
  }

  con->local_port = -1;
  con->remote_port = -1;
  if (con->xce_handle != NULL)
      xenevtchn_close(con->xce_handle);
  ...
  rc = xenevtchn_bind_interdomain(con->xce_handle,
      dom->domid, remote_port);

  if (rc == -1) {
      err = errno;
      xenevtchn_close(con->xce_handle);
      con->xce_handle = NULL;
      goto out;
  }
  ```
  ```c
  /* tools/console/daemon/io.c:1286-1299 */
  static void maybe_add_console_tty_fd(struct console *con)
  {
      if (con->master_fd != -1) {
          short events = 0;
          if (!con->d->is_dead && ring_free_bytes(con))
              events |= POLLIN;
  ...
  /* tools/console/daemon/io.c:1046-1055 */
      } else if (domain_is_valid(dom->domid)) {
          prod = intf->in_prod;
          for (i = 0; i < len; i++) {
              intf->in[MASK_XENCONS_IDX(prod++, intf->in)] =
                  msg[i];
          }
          xen_wmb();
          intf->in_prod = prod;
          xenevtchn_notify(con->xce_handle, con->local_port);
  ```
  ```c
  /* tools/libs/evtchn/linux.c:69-71 */
  int xenevtchn_notify(xenevtchn_handle *xce, evtchn_port_t port)
  {
      int fd = xce->fd;
  ```
  Consequences:
  - `shown`: Immediate NULL pointer dereference (`SIGSEGV`) in dom0 `xenconsoled` (`tools/libs/evtchn/linux.c:71`) as soon as at least 1 byte is written to the qube's console PTY slave, terminating `xenconsoled` for all domains and hypervisor logging on the host.
  - `shown`: `tools/hotplug/Linux/systemd/xenconsoled.service.in` specifies `Type=simple` with no `Restart=` directive, so `xenconsoled` remains dead until manually restarted or dom0 is rebooted.

- **Preconditions under Qubes defaults and unknowns:**
  - Attacker runs in any PVH qube, HVM qube, driver domain (`sys-net`, `sys-usb`), or Linux stubdomain with kernel access (able to issue `EVTCHNOP_close` and write its own XenStore node `/local/domain/<domid>/console/backend-id`).
  - XSM is off by default (dummy policy permits `EVTCHNOP_close` on a guest's own non-Xen event channel, `event_channel.c:717`).
  - Requires at least 1 byte of input to be written to the attacking qube's console PTY slave from dom0 (for example, an administrator running `xl console <vm>`, `virsh console <vm>`, or opening `qvm-console-dispvm` and sending a keystroke).
  - Could not establish whether any automated Qubes dom0 service writes to guest console PTYs without user action (code search in `qubes-core-admin` showed only user-invoked console attachment).

- **Decisive observation for a lab test:**
  Observe `xenconsoled` running normally in dom0, then after an unprivileged qube closes its console event channel port and writes to `/local/domain/<domid>/console/backend-id`, attach to that qube's console PTY from dom0 and send a single byte. Verify `xenconsoled` dies with `SIGSEGV` (signal 11) in `xenevtchn_notify()` called from `handle_tty_read()` (`io.c:1054`), and verify `systemctl status xenconsoled` remains failed/inactive rather than auto-restarting.

- **Duplicate search:**
  - `git log -L 1046,1058:tools/console/daemon/io.c` and `git log -L 734,768:tools/console/daemon/io.c` in newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `ce17dc6742`): identical code, not fixed upstream.
  - `xsa-history.tsv`: no entries for `tools/console/daemon/io.c`.
  - Tracker grep (`/srv/qubes-lab/tracker/`): `handle_tty_read` and `console_create_ring` have zero matches; `ENTRY-XEN-20261217/INVENTORY.md:112` noted `console/backend-id` is guest-writable but did not identify this crash.

- **Comparison with `r43`:**
  Identical bug exists in `r43` (`tools/console/daemon/io.c:735-765,1019-1059,1282-1296`). The only r43->r44 diff in `console_create_ring()` adds `con->interface->connection = XENCONSOLE_CONNECTED;` at `out:`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/console/daemon/io.c:handle_tty_read -k 10`: checked `handle_console_tty` (`io.c:1302`), `handle_tty_write` (`io.c:1061`, does not call `xenevtchn_*`), `console_handle_broken_tty` (`io.c:1008`), `handle_ring_read` (`io.c:1101`, guarded by `con->xce_handle != NULL` in `handle_console_ring:1129`), `handle_console_ring` (`io.c:1126`).
  - `xenidx.py similar r44:tools/console/daemon/io.c:console_create_ring -k 10`: checked `console_unmap_interface` (`io.c:667`), `console_init` (`io.c:811`), `tools/console/client/main.c:main`.
  - `xenidx.py query --tree r44 "xenevtchn_notify or xenevtchn_unmask called when event channel handle can be NULL" -k 10`: checked `tools/libs/light/libxl_event.c:libxl__ev_evtchn_wait` (`978-1011`, initializes `CTX->xce` via `libxl__ctx_evtchn_init()` and checks `rc` before `xenevtchn_unmask`); also checked `console_evtchn_unmask` (`io.c:1080-1099`) and proved `xenevtchn_unmask(NULL)` is NOT reachable because `handle_io:1462-1463` cleans up `d->is_dead` domains before the next loop and `console_create_ring:744` sets `local_port = -1` before closing `xce_handle`.

- **Optional features / parameters and Qubes defaults:**
  - Console 0 (`type = "xenconsoled"`): enabled for every PVH/HVM qube via `qubes-core-admin/templates/libvirt/xen.xml:249-251` (`<console type="pty"><target type="xen" port="0"/></console>`) and `libxl_create.c:1870-1873,1912-1915`, and for Linux stubdomains via `libxl_dm.c:2312-2336,2373` (Qubes patch `0616-libxl-do-not-start-qemu-in-dom0-just-for-extra-conso.patch`); guest cannot change `type`, `ring-ref`, or `port` (`ro_front`), but owns `backend-id` (`front`) and its own event channel.
  - `xenconsoled.service`: enabled by default via `qubes-core-admin-linux/system-config/75-qubes-dom0.preset:36` and `qubes-vmm-xen/xen.spec.in:711`; `tools/hotplug/Linux/systemd/xenconsoled.service.in` has no `Restart=`; guest cannot change.
  - XSM: off by default (`xen/.config`); guest cannot change.

- **Ratings:**
  - `defect: high` — Clear unchecked NULL pointer dereference in dom0 root daemon caused by inconsistent error teardown in `console_create_ring()`.
  - `trigger under Qubes defaults: medium` — Any unprivileged qube or stubdomain can arm the NULL `xce_handle` state deterministically under Qubes defaults, but triggering the actual `SIGSEGV` requires at least 1 byte of console input from dom0 (e.g., an admin opening `xl console` or `qvm-console-dispvm`).

---

## LEAD X44-0212-02 | tools/console/daemon/io.c:1270 | Guest-triggerable perpetual 1 ms (1,000 Hz) `poll()` spin loop in dom0 `xenconsoled`

- **Path from attacker to line:**
  1. Guest sends `RATE_LIMIT_ALLOWANCE` (30) notifications on its console event channel within one `RATE_LIMIT_PERIOD` (200 ms): `handle_io()` (`io.c:1455`) -> `handle_console_ring()` (`io.c:1135`) -> `handle_ring_read()` (`io.c:1118`) increments `con->event_count` to `30` with `con->next_period = T0 + 200` ms.
  2. Before `T0 + 200` ms elapses, the guest closes its console event channel (`EVTCHNOP_close(remote_port)` -> `xen/common/event_channel.c:819`) and writes guest-writable `/local/domain/<domid>/console/backend-id` (`libxl_console.c:325`, `libxl_device.c:188-191,245-248`).
  3. `handle_io()` (`io.c:1446`) -> `handle_xs()` (`io.c:1159`) -> `console_create_ring()` (`io.c:735-765`) fails `xenevtchn_bind_interdomain()` and sets `con->local_port = -1`, `con->remote_port = -1`, `con->xce_handle = NULL`, while leaving `con->event_count == 30` and `con->next_period == T0 + 200` ms unchanged.
  4. Once `now > T0 + 200` ms, on every iteration of `handle_io()` (`io.c:1384-1403`):
     - `console_evtchn_unmask()` (`io.c:1084`) sees `!console_enabled(con)` (`con->local_port == -1`) and returns early without resetting `con->event_count` or advancing `con->next_period`.
     - `maybe_add_console_evtchn_fd()` (`io.c:1270-1274`) checks `con->event_count >= RATE_LIMIT_ALLOWANCE` without checking `console_enabled(con)` or `con->xce_handle != NULL`, setting `next_timeout = con->next_period` (permanently in the past).
     - `handle_io()` (`io.c:1396-1403`) computes `duration = next_timeout - now <= 0`, clamps `duration = 1`, and calls `poll(fds, nr_fds, 1)`.

- **What the attacker controls and what goes wrong:**
  The guest drives `con->event_count >= 30`, then forces `con->local_port = -1` via `EVTCHNOP_close` + writing `console/backend-id`. Because `console_evtchn_unmask()` gates reset on `console_enabled(con)` while `maybe_add_console_evtchn_fd()` does not, the stale `event_count` and expired `next_period` are never cleared:
  ```c
  /* tools/console/daemon/io.c:1080-1099 */
  static void console_evtchn_unmask(struct console *con, void *data)
  {
      long long now = *(long long *)data;

      if (!console_enabled(con))
          return;
      ...
  }

  /* tools/console/daemon/io.c:1266-1284 */
  static void maybe_add_console_evtchn_fd(struct console *con, void *data)
  {
      long long next_timeout = *((long long *)data);

      if (con->event_count >= RATE_LIMIT_ALLOWANCE) {
          /* Determine if we're going to be the next time slice to expire */
          if (!next_timeout ||
              con->next_period < next_timeout)
              next_timeout = con->next_period;
      } else if (con->xce_handle != NULL) {
  ...
  /* tools/console/daemon/io.c:1396-1403 */
      if (next_timeout) {
          long long duration = (next_timeout - now);
          if (duration <= 0) /* sanity check */
              duration = 1;
          poll_timeout = (int)duration;
      }

      ret = poll(fds, nr_fds, next_timeout ? poll_timeout : -1);
  ```
  Consequences:
  - `shown`: Dom0 `xenconsoled` executes `poll(..., 1)` and wakes up 1,000 times per second permanently until the attacking domain is destroyed, with zero further guest activity and zero dom0 user interaction, preventing dom0 CPU idle states and adding continuous syscall/power overhead.
  - `shown`: Every 1 ms timeout returns `ret == 0` and hits `if (ret <= 0) continue;` at `io.c:1436-1437`, continuously exposing all other domains on the host to the stale pollfd index bug in `LEAD X44-0212-03`.

- **Preconditions under Qubes defaults and unknowns:**
  - Attacker runs in any PVH qube, HVM qube, driver domain, or Linux stubdomain with kernel access to close its console event channel and write `/local/domain/<domid>/console/backend-id`.
  - Requires no dom0 user interaction, no non-default flags, and works on an otherwise completely idle system.
  - No significant unknowns remain; every branch is established directly from code.

- **Decisive observation for a lab test:**
  Run `strace -c` or `strace -e poll` on dom0 `xenconsoled` before and after an unprivileged qube triggers 30 console events within 200 ms, closes its console event channel, and writes `/local/domain/<domid>/console/backend-id`, then goes completely idle. Observe `xenconsoled` entering an unending loop of `poll(..., 1) = 0 (Timeout)` calls (~1,000/sec) that persists until the qube is shut down.

- **Duplicate search:**
  - `git log -L 1266,1284:tools/console/daemon/io.c` and `git log -L 734,768:tools/console/daemon/io.c` in newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `ce17dc6742`): unchanged since commit `11b933a228`, not fixed upstream.
  - `xsa-history.tsv`: no entries for `tools/console/daemon/io.c`.
  - Tracker grep (`/srv/qubes-lab/tracker/`): zero matches for `maybe_add_console_evtchn_fd` or `console_evtchn_unmask`.

- **Comparison with `r43`:**
  Identical code in `r43` (`tools/console/daemon/io.c:735-765,1080-1099,1262-1280,1392-1399`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/console/daemon/io.c:maybe_add_console_evtchn_fd -k 10`: checked `console_evtchn_unmask` (`io.c:1080`, paired defect), `maybe_add_console_tty_fd` (`io.c:1286`, covered in `LEAD X44-0212-01`/`03`), `console_close_evtchn` (`io.c:942`, leaves `local_port != -1` but only called on `shutdown_domain` which `handle_io:1462` always cleans up before the next loop), `tools/libs/light/libxl_event.c:evtchn_fd_callback`.
  - `xenidx.py query --tree r44 "rate limit event counter and poll timeout not reset when channel disabled" -k 10`: checked `xen/arch/x86/irq.c:irq_ratelimit_timer_fn` (uses kernel timer, unrelated), `tools/console/daemon/io.c:console_evtchn_unmask` and `maybe_add_console_evtchn_fd` (this defect), `tools/xenstored/core.c:initialize_fds` (`515-516`, `wrl_check_timeout` checks active domain state properly).

- **Optional features / parameters and Qubes defaults:**
  - `RATE_LIMIT_ALLOWANCE` (30) and `RATE_LIMIT_PERIOD` (200 ms): compile-time constants in `io.c:59,61`, always active; guest cannot change.
  - Console 0 (`type = "xenconsoled"`, guest-writable `backend-id`): enabled by default for all Qubes qubes and Linux stubdomains (`qubes-core-admin/templates/libvirt/xen.xml:249-251`, `libxl_console.c:325`, `libxl_dm.c:2312-2336`); guest owns `backend-id` and its event channel.

- **Ratings:**
  - `defect: high` — Clear invariant violation between `console_evtchn_unmask()` (`console_enabled` guard) and `maybe_add_console_evtchn_fd()` (no `console_enabled`/`xce_handle` guard) combined with `console_create_ring()` not resetting `event_count`.
  - `trigger under Qubes defaults: high` — Trivially and deterministically triggered by any single unprivileged qube or stubdomain with no dom0 interaction required.

---

## LEAD X44-0212-03 | tools/console/daemon/io.c:1436 | Stale `master_pollfd_idx` / `xce_pollfd_idx` across `poll()` timeouts and `EINTR` causes cross-fd `revents` aliasing (PTY churn under Qubes defaults; permanent hang under `--overflow-data=keep`)

- **Path from attacker to line:**
  1. Iteration 1: `handle_io()` (`io.c:1370-1391`) calls `reset_fds()` (which zeroes `fds[]` and sets `nr_fds = 0`, but does NOT reset `con->master_pollfd_idx` or `con->xce_pollfd_idx` to `-1`), then adds a console's `master_fd` (index `M`) and/or `xce_handle` fd (index `K`) to `fds[]`.
  2. `poll(fds, nr_fds, poll_timeout)` (`io.c:1403`) returns `ret == 0` (timeout, triggered whenever any guest has `event_count >= 30`, or every 1 ms via `LEAD X44-0212-02`) or `ret == -1, errno == EINTR` (e.g. dom0 `SIGHUP` logrotate).
  3. `handle_io()` takes `continue` at `io.c:1418` (`EINTR`) or `io.c:1436-1437` (`if (ret <= 0) continue;`), skipping the post-poll loop (`io.c:1451-1464`) where `handle_console_ring()` (`io.c:1138`) and `handle_console_tty()` (`io.c:1317`) normally reset `con->xce_pollfd_idx = -1` and `con->master_pollfd_idx = -1`.
  4. Iteration 2: `reset_fds()` (`io.c:1370`) again leaves `con->master_pollfd_idx == M` and `con->xce_pollfd_idx == K`.
     - **Path A (Qubes defaults, `discard_overflowed_data == 1`):** Guest sets `intf->in_prod = intf->in_cons + 1024` (or `> 1024`) so `ring_free_bytes(con) == 0` while `buffer_empty(&con->buffer)` is true. `maybe_add_console_tty_fd()` (`io.c:1286-1300`) computes `events == 0`, skips `set_fds()`, and leaves `con->master_pollfd_idx == M`. Meanwhile, another fd (another domain's evtchn/tty, or this domain's own `xce_handle` fd once unmasked) is assigned slot `fds[M]`. When `fds[M]` becomes ready (`POLLIN`, `POLLOUT`, or `POLLERR`/`POLLHUP`), `handle_console_tty()` (`io.c:1302-1317`) reads `fds[M].revents` as if it belonged to `con->master_fd`!
     - **Path B (`--overflow-data=keep`, `discard_overflowed_data == 0`, non-Qubes default):** Once a domain's unread output fills `con->buffer.max_capacity`, `buffer_available(con)` (`io.c:299-307`) returns `false`. `maybe_add_console_evtchn_fd()` (`io.c:1276`) skips `set_fds()` and leaves `con->xce_pollfd_idx == K`. Another fd receives slot `fds[K]` and gets `POLLIN`; `handle_console_ring()` (`io.c:1126-1136`) reads `fds[K].revents & POLLIN` and calls `handle_ring_read(con)` -> `xenevtchn_pending(con->xce_handle)` (`io.c:1108`) -> blocking `read(xce->fd, &port, 4)` (`tools/libs/evtchn/linux.c:39,129`) on an evtchn fd that has no pending event!

- **What the attacker controls and what goes wrong:**
  The guest controls `event_count >= 30` (inducing `poll()` timeout `ret == 0`), `intf->in_cons`/`intf->in_prod` (controlling `ring_free_bytes(con)`), and its own event-channel readiness on the aliased slot `fds[M]`:
  ```c
  /* tools/console/daemon/io.c:1259-1264 */
  static void reset_fds(void)
  {
      nr_fds = 0;
      if (fds)
          memset(fds, 0, sizeof(struct pollfd) * current_array_size);
  }

  /* tools/console/daemon/io.c:1286-1300 */
  static void maybe_add_console_tty_fd(struct console *con)
  {
      if (con->master_fd != -1) {
          short events = 0;
          if (!con->d->is_dead && ring_free_bytes(con))
              events |= POLLIN;

          if (!buffer_empty(&con->buffer))
              events |= POLLOUT;

          if (events)
              con->master_pollfd_idx =
                  set_fds(con->master_fd, events|POLLPRI);
      }
  }

  /* tools/console/daemon/io.c:1416-1438 */
  if (ret == -1) {
      if (errno == EINTR)
          continue;
      ...
  }
  ...
  if (ret <= 0)
      continue;
  ```
  Consequences:
  - `shown` (Path A, Qubes defaults): When `fds[M]` reports `POLLOUT` (from another domain's TTY) while `con->buffer` is empty (`size == 0`), `handle_console_tty()` calls `handle_tty_write()` (`io.c:1069-1074`), which executes `write(con->master_fd, ..., 0)` returning `0 < 1` and invokes `console_handle_broken_tty()`, closing and recreating `con`'s PTY (disconnecting attached console clients and rewriting `/local/domain/<domid>/console/tty`). Similarly, when `fds[M]` reports `POLLIN` (e.g. the guest's own `xce_handle` taking slot `M`) and the guest restores `in_prod = in_cons` before `handle_tty_read()`, non-blocking `read(con->master_fd, ...)` returns `-1 (EAGAIN)`, which `io.c:1044-1045` also treats as a broken TTY and destroys/recreates the PTY. When `fds[M]` reports error/hangup flags (`~(POLLIN|POLLOUT|POLLPRI)`), `console_handle_broken_tty()` runs on the wrong domain.
  - `shown` (Path B, `--overflow-data=keep` only): `handle_console_ring()` invokes `handle_ring_read()` -> `xenevtchn_pending()` (`tools/libs/evtchn/linux.c:39,129`, opened without `O_NONBLOCK`), permanently blocking single-threaded dom0 `xenconsoled` until the aliased domain happens to send an event or `xenconsoled` receives a signal. (Note: `fds` never shrinks and is zeroed by `reset_fds()`, so stale indices cannot read out of bounds of `fds[]`.)

- **Preconditions under Qubes defaults and unknowns:**
  - Path A: Works under Qubes defaults (`discard_overflowed_data = 1`) from any unprivileged PVH/HVM qube, driver domain, or stubdomain; single-guest self-aliasing works deterministically (rate-limit timeout sets `master_pollfd_idx = 2` while `xce_handle` is omitted, then next iteration `xce_handle` takes `fds[2]` while `master_fd` is omitted via `in_prod - in_cons == 1024`).
  - Path B (permanent hang): Requires `--overflow-data=keep` (`discard_overflowed_data = 0`), which is **not** Qubes's default (`xenconsoled.service.in` omits `-o`, leaving `discard_overflowed_data = 1` at `main.c:41`).

- **Decisive observation for a lab test:**
  - Under Qubes defaults (Path A): On a single idle qube, send 30 console events to trigger a `poll()` timeout (`ret == 0`) while `master_pollfd_idx` is populated, then set `in_prod = in_cons + 1024` during the 200 ms window so `maybe_add_console_tty_fd()` omits `master_fd` on wakeup, then restore `in_prod = in_cons` and send one console event; observe `/local/domain/<domid>/console/tty` changing to a new `/dev/pts/N` (and any attached `xl console` disconnecting) because `handle_tty_read()` hit `EAGAIN` on the aliased `fds[M]` slot.
  - Under `--overflow-data=keep` (Path B): Fill a qube's 1 MiB output buffer so `buffer_available()` returns `false` after a `poll()` timeout, trigger `POLLIN` on the fd occupying the stale `xce_pollfd_idx` slot, and observe `xenconsoled` blocking indefinitely in `read(evtchn_fd, ...)` (`xenevtchn_pending()`).

- **Duplicate search:**
  - `git log -L 1430,1465:tools/console/daemon/io.c` in newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `ce17dc6742`): unchanged since commit `2a9e1692c9`, not fixed upstream.
  - `xsa-history.tsv`: no entries for `tools/console/daemon/io.c`.
  - Tracker grep (`/srv/qubes-lab/tracker/`): zero matches for `master_pollfd_idx`, `xce_pollfd_idx`, or `reset_fds`.

- **Comparison with `r43`:**
  Identical code in `r43` (`tools/console/daemon/io.c:1255-1296,1412-1460`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/console/daemon/io.c:handle_io -k 10` and `xenidx.py query --tree r44 "pollfd array index not reset after poll timeout or EINTR causing stale fd check" -k 10`:
    - Checked `tools/libs/light/libxl_event.c:afterpoll_check_fd` (`1334-1376`): explicitly checks `if (slot >= nfds) continue;` and `if (fds[slot].fd != fd) continue;` to prevent stale slot aliasing, and `evtchn_fd_callback` (`905-912`) explicitly re-polls via `libxl__fd_poll_recheck()` before `xenevtchn_pending()` because `/dev/xen/evtchn` blocks.
    - Checked `tools/xenstored/core.c:initialize_fds` (`492-534`) and `tools/xenstored/posix.c:handle_special_fds` (`377-403`): `xenstored` unconditionally calls `set_fd()` for every socket connection and special fd on each iteration, so indices do not go stale across iterations.

- **Optional features / parameters and Qubes defaults:**
  - `discard_overflowed_data`: defaults to `1` (`main.c:41`), not overridden by `tools/hotplug/Linux/systemd/xenconsoled.service.in` (Patch `1004`). Guest cannot change it. Path A works with default `1`; Path B requires non-default `-o keep` (`0`).

- **Ratings:**
  - `defect: high` — Textbook pollfd-index lifecycle bug causing cross-fd `revents` aliasing (and permanent daemon deadlock under `--overflow-data=keep`).
  - `trigger under Qubes defaults: high` (for Path A PTY teardown/churn under default `discard_overflowed_data = 1`; `low` for Path B permanent hang since Qubes does not pass `--overflow-data=keep`).

---

## LEAD X44-0212-04 | tools/console/daemon/io.c:799 | Unthrottled guest-triggerable XenStore watch flood and evtchn churn via guest-writable `/local/domain/<domid>/console/backend-id`

- **Path from attacker to line:**
  1. `libxl__device_console_add()` (`tools/libs/light/libxl_console.c:325`) appends `"backend-id"` to `front` (`fents`) rather than `ro_front`, so `libxl__device_generic_add()` (`tools/libs/light/libxl_device.c:26-28,188-191,245-248`) grants `device->domid` ownership (`frontend_perms`) of `/local/domain/<domid>/console/backend-id`.
  2. `watch_domain()` (`io.c:799`) registers a subtree watch (`depth = -1`) on `con->xspath` (`/local/domain/<domid>/console`).
  3. Any guest write to `/local/domain/<domid>/console/backend-id` (or creating/deleting subkeys underneath it) causes `xenstored` `fire_watches()` (`tools/xenstored/watch.c:48-60,159-162`) to queue a watch event with token `"dom<domid>"` to `xenconsoled`.
  4. `handle_io()` (`io.c:1446`) -> `handle_xs()` (`io.c:1141-1163`) reads the watch event with no per-domain rate limit and invokes `console_iter_int_arg1(dom, console_create_ring)` (`io.c:1159`).
  5. `console_create_ring()` (`io.c:679-767`) executes 3 synchronous XenStore reads (`ring-ref`, `port`, `type`) and 1 `xc_evtchn_status()` hypercall; if the guest also closed `remote_port` (`EVTCHNOP_close`), it additionally performs `xenevtchn_open()` (`open("/dev/xen/evtchn")`), `xenevtchn_bind_interdomain()` (`ioctl`), and `xenevtchn_close()` (`close`) on every watch event.

- **What the attacker controls and what goes wrong:**
  The guest writes `/local/domain/<domid>/console/backend-id` repeatedly (and may close `remote_port`). Unlike `handle_ring_read()` (rate-limited to `30` events / `200` ms), `handle_xs()` has no throttling on `dom<domid>` watches:
  ```c
  /* tools/console/daemon/io.c:797-801 */
  snprintf(domid_str, sizeof(domid_str), "dom%u", dom->domid);
  if (watch) {
      success = xs_watch(xs, con->xspath, domid_str);
      if (success)
          console_iter_int_arg1(dom, console_create_ring);
  ...
  /* tools/console/daemon/io.c:1154-1160 */
  else if (sscanf(vec[XS_WATCH_TOKEN], "dom%u", &domid) == 1) {
      dom = lookup_domain(domid);
      if (dom && dom->is_dead == false)
          console_iter_int_arg1(dom, console_create_ring);
  }
  ```
  Consequences:
  - `shown`: Each guest write to `console/backend-id` forces single-threaded dom0 `xenconsoled` to perform 3 synchronous XenStore round-trips + 1 hypercall (and `/dev/xen/evtchn` open/ioctl/close churn if `remote_port` is closed), bounded only by `xenstored`'s write rate limiter (`WRL_RATE = 200` writes/s global replenishment, `WRL_GBURST = 1000`, `WRL_DBURST = 10` in `tools/xenstored/domain.c:182-184`), amplifying each guest XenStore write into 3 dom0 XenStore reads + hypercall/fd churn and saturating `xenconsoled` and `xenstored` during bursts.
  - `shown`: Serves as the unprivileged entry trigger enabling `LEAD X44-0212-01` and `LEAD X44-0212-02`.

- **Preconditions under Qubes defaults and unknowns:**
  - Any PVH qube, HVM qube, driver domain, or Linux stubdomain can write `/local/domain/<domid>/console/backend-id` under Qubes defaults.
  - Note: `xenstored`'s write rate limiter (`tools/xenstored/domain.c:180-193`) caps sustained guest XenStore write rate (preventing infinite CPU spin from a single guest once burst credits drain, while still permitting sustained ~200/s watch triggers and 1,000-write bursts).

- **Decisive observation for a lab test:**
  From an unprivileged qube, write repeatedly to `/local/domain/<domid>/console/backend-id` (with `remote_port` closed) and trace dom0 `xenconsoled` syscalls (`strace -e openat,ioctl,close` on `/dev/xen/evtchn` and `xenstored` socket traffic), observing unthrottled `console_create_ring()` execution and repeated `/dev/xen/evtchn` open/bind/close cycles in dom0.

- **Duplicate search:**
  - `git log -L` on `tools/console/daemon/io.c` in newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `ce17dc6742`): unchanged, not fixed upstream.
  - `xsa-history.tsv`: no entries for `tools/console/daemon/io.c`.
  - Tracker grep (`/srv/qubes-lab/tracker/`): `ENTRY-XEN-20261217/INVENTORY.md:112` noted `backend-id` is guest-writable, but no advisory, PR, or issue reports the unthrottled watch amplification / `console_create_ring()` re-entry defect.

- **Comparison with `r43`:**
  Identical code in `r43` (`tools/console/daemon/io.c:791-809,1141-1163`; `tools/libs/light/libxl_console.c:325`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/console/daemon/io.c:watch_domain -k 10`: checked `handle_xs` (`io.c:1141`), `tools/xenstored/watch.c:do_watch`.
  - `xenidx.py query --tree r44 "xenstore watch on guest frontend directory triggering unthrottled reconnect" -k 10`: checked `tools/libs/light/libxl_device.c:backend_watch_callback` (`1762-1848`, watches dom0 backend state node, not guest-writable frontend subtree) and `tools/libs/light/libxl_event.c:watchfd_callback` (`681-757`).

- **Optional features / parameters and Qubes defaults:**
  - `libxl__device_console_add()` (`libxl_console.c:325`) puts `backend-id` in `fents` for all domains with console 0; Qubes uses this path for all PVH/HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:249-251`) and Linux stubdomains (`libxl_dm.c:2312-2336,2373`). Guest owns `backend-id`.
  - `xenstored` WRL defaults (`WRL_RATE=200`, `WRL_GBURST=1000`, `WRL_DBURST=10`, `tools/xenstored/domain.c:182-184`); guest cannot change.

- **Ratings:**
  - `defect: medium` — Watching a directory containing a guest-writable child node without filtering by path (`vec[XS_WATCH_PATH]`) or rate-limiting violates XenStore trust separation (and breaks XSA-175's intent for console 0).
  - `trigger under Qubes defaults: high` — Reachable by every unprivileged qube and stubdomain with zero special configuration (standalone DoS impact is moderated by `xenstored` WRL, while its main severity is enabling `LEAD X44-0212-01` and `LEAD X44-0212-02`).

---

## LEAD X44-0212-05 | tools/console/daemon/io.c:351 | Global `log_time_guest_needts` shared across all guest consoles allows cross-domain log timestamp corruption

- **Path from attacker to line:**
  1. `xenconsoled` starts with `--log=all --timestamp=all` under Qubes defaults (`1004-systemd-enable-xenconsoled-logging-by-default.patch`, `tools/hotplug/Linux/systemd/xenconsoled.service.in:9-15`), setting `log_guest = 1` and `log_time_guest = 1`.
  2. Attacker qube A outputs console bytes into `intf->out[]` and notifies its console event channel -> `handle_io()` (`io.c:1455`) -> `handle_console_ring()` (`io.c:1135`) -> `handle_ring_read()` (`io.c:1120`) -> `buffer_append()` (`io.c:348-351`) -> `write_with_timestamp(con->log_fd, ..., size, &log_time_guest_needts)` (`io.c:268-297`).
  3. Line `io.c:287` writes `*needts = found_nl;` into the single process-global `static int log_time_guest_needts` (`io.c:73`), which is shared by every guest domain in `buffer_append()` (`io.c:351`) and `create_console_log()` (`io.c:474`).
  4. When victim qube B next writes to its console ring, `buffer_append()` passes the same `&log_time_guest_needts` to `write_with_timestamp()`.

- **What the attacker controls and what goes wrong:**
  Qube A controls whether its console output ends with `\n` (`found_nl = 1`) or a non-newline byte (`found_nl = 0`), mutating the shared `log_time_guest_needts` read by qube B's console logging:
  ```c
  /* tools/console/daemon/io.c:72-73 */
  static int log_time_hv_needts = 1;
  static int log_time_guest_needts = 1;

  /* tools/console/daemon/io.c:347-351 */
  if (log_time_guest) {
      logret = write_with_timestamp(
          con->log_fd,
          buffer->data + buffer->size - size,
          size, &log_time_guest_needts);
  }
  ```
  Consequences:
  - `shown`: If qube A ends a ring write without `\n`, `log_time_guest_needts` becomes `0`, suppressing the `[YYYY-MM-DD HH:MM:SS] ` timestamp prefix on the next line logged in qube B's `/var/log/xen/console/guest-<B>.log`. Conversely, if qube B wrote a partial line (`needts == 0`) and qube A writes `\n` (or a new domain opens a log via `create_console_log:474`), `log_time_guest_needts` resets to `1`, injecting a timestamp mid-line into qube B's log file.
  - `inferred`: Low-impact cross-domain log formatting corruption (no confidentiality leak or memory corruption; log parsers relying on per-line timestamps in dom0 guest console logs can misparse another domain's lines).

- **Preconditions under Qubes defaults and unknowns:**
  - Active by default in Qubes OS (`--log=all --timestamp=all` via Patch `1004`).
  - Any PVH/HVM qube, driver domain, or Linux stubdomain writing to its console triggers it against any other running domain.
  - No unknowns.

- **Decisive observation for a lab test:**
  Have qube A write a byte without `\n` to `/dev/hvc0`, then have qube B write `"hello\n"` to `/dev/hvc0`; observe that `"hello\n"` in dom0's `/var/log/xen/console/guest-<B>.log` lacks its `[YYYY-MM-DD HH:MM:SS] ` timestamp prefix.

- **Duplicate search:**
  - `git log` / `git grep` on newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `ce17dc6742`): `static int log_time_guest_needts = 1;` at `io.c:73` is unchanged and unfixed upstream.
  - `xsa-history.tsv`: no entries for `tools/console/daemon/io.c`.
  - Tracker grep (`/srv/qubes-lab/tracker/`): zero matches for `log_time_guest_needts`.

- **Comparison with `r43`:**
  Identical code in `r43` (`tools/console/daemon/io.c:73,351,474`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/console/daemon/io.c:buffer_append -k 10` and `xenidx.py query --tree r44 "console log write with timestamp and unbounded log file growth" -k 10`: checked `create_hv_log` (`io.c:411`) and `handle_hv_logs` (`io.c:1165`) (use `log_time_hv_needts` for the single hypervisor log, so not shared across multiple files) and `create_console_log` (`io.c:436`, also writes to shared `log_time_guest_needts` at `io.c:474`).

- **Optional features / parameters and Qubes defaults:**
  - `--log=all --timestamp=all`: enabled by Qubes Patch `1004-systemd-enable-xenconsoled-logging-by-default.patch` (`tools/hotplug/Linux/systemd/xenconsoled.service.in:9-15`); guest cannot change.

- **Ratings:**
  - `defect: medium` — Clear bug: per-console state stored in a single global static variable shared across all domains.
  - `trigger under Qubes defaults: high` — Trivially triggered by any guest under Qubes defaults (though security impact is low: cross-domain timestamp omission/injection in dom0 logs).

---

## LEAD X44-0212-06 | tools/console/daemon/io.c:348 | [KNOWN DUPLICATE: Advisory 60 / `qubes-vmm-xen#230`] Unbounded dom0 console log growth with 23x timestamp expansion, 4,096 unbuffered `write()` syscalls per 2 KiB ring, and `ENOSPC` syslog flood

- **Path from attacker to line:**
  1. Qubes enables `--log=all --timestamp=all --replace-escape` by default (`1004-systemd-enable-xenconsoled-logging-by-default.patch`, `tools/hotplug/Linux/systemd/xenconsoled.service.in:9-15`), opening `/var/log/xen/console/guest-<name>.log` via `create_console_log()` (`io.c:467`) while `qubes-vmm-xen/xen.logrotate` has no `size`/`maxsize` cap.
  2. Attacker qube fills its 2,048-byte `intf->out[]` ring with `'\n'` bytes and signals its console event channel up to `RATE_LIMIT_ALLOWANCE = 30` times per `RATE_LIMIT_PERIOD = 200` ms (150 events/s).
  3. `handle_io()` (`io.c:1455`) -> `handle_console_ring()` (`io.c:1135`) -> `handle_ring_read()` (`io.c:1120`) -> `buffer_append()` (`io.c:345-362`) -> `write_with_timestamp()` (`io.c:268-297`) -> `write_all()` (`io.c:241-266`) -> `do_replace_escape()` (`io.c:229-239`).

- **What the attacker controls and what goes wrong:**
  The guest controls every byte in `intf->out[0..2047]`. `write_with_timestamp()` splits on every `'\n'` and invokes `write_all()` twice per newline (once for the 22-byte timestamp `"[YYYY-MM-DD HH:MM:SS] "`, once for `"\n"`), with no per-file byte cap in `buffer_append()`:
  ```c
  /* tools/console/daemon/io.c:277-286 */
  while (data <= last_byte) {
      const char *nl = memchr(data, '\n', last_byte + 1 - data);
      int found_nl = (nl != NULL);
      if (!found_nl)
          nl = last_byte;

      if ((*needts && write_all(fd, ts, tslen))
          || write_all(fd, data, nl + 1 - data))
          return -1;
  ...
  /* tools/console/daemon/io.c:345-362 */
  if (con->log_fd != -1) {
      int logret;
      if (log_time_guest) {
          logret = write_with_timestamp(
              con->log_fd,
              buffer->data + buffer->size - size,
              size, &log_time_guest_needts);
      } else { ... }
      if (logret < 0)
          dolog(LOG_ERR, "Write to log failed "
                "on domain %d: %d (%s)\n",
                dom->domid, errno, strerror(errno));
  }
  ```
  Consequences:
  - `shown`: Each 2,048-byte `'\n'`-filled batch expands 23x into 47,104 bytes via 4,096 unbuffered `write(2)` syscalls in single-threaded dom0 `xenconsoled` (~6.74 MiB/s, ~24 GiB/hour per qube at 150 events/s), allowing dom0 filesystem exhaustion between `logrotate` runs.
  - `shown`: Once dom0 hits `ENOSPC`, `buffer_append()` logs `dolog(LOG_ERR, ...)` (`syslog` + `stderr`/journald) up to 150 times/s per qube without rate limiting.

- **Preconditions under Qubes defaults and unknowns:**
  - Active by default in Qubes OS (`Patch 1004` enables `--log=all --timestamp=all --replace-escape`; `qubes-vmm-xen/xen.logrotate` uses weekly rotation with `copytruncate` and no `maxsize`).
  - Any PVH/HVM qube, driver domain, or Linux stubdomain can trigger it.

- **Decisive observation for a lab test:**
  Already documented and closed as duplicate (do not re-submit): write continuous `'\n'` bytes from an unprivileged qube to `/dev/hvc0` and observe `/var/log/xen/console/guest-<name>.log` growing at ~6.74 MiB/s with 4,096 `write(2)` syscalls per 2 KiB batch in dom0 `xenconsoled`.

- **Duplicate search:**
  - **DUPLICATE OF EARLIER SUBMISSION (DO NOT RE-SUBMIT):**
    - Tracker Advisory 60: `advisories/02-outside-threat-model-worth-fixing/60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md`
    - Qubes PR `QubesOS/qubes-vmm-xen#230` (`xenconsoled: bound per-file console log growth (64 MiB)`), closed by `@marmarek` on 11 Dec 2026 ("may cause loosing important logs").
    - Upstream RFC patch sent to `xen-devel` on 11 Dec 2026 (`[RFC PATCH] tools/xenconsoled: bound per-file console log growth`, `msg00841.html`).
  - `git log` in newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `ce17dc6742`): unchanged, still present in `r44` and `dev-qubes`.
  - `xsa-history.tsv`: no entries for `tools/console/daemon/io.c`.

- **Comparison with `r43`:**
  Identical code in `r43` (`tools/console/daemon/io.c:268-297,345-362`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/console/daemon/io.c:buffer_append -k 10` and `xenidx.py query --tree r44 "console log write with timestamp and unbounded log file growth" -k 10`: checked `handle_hv_logs` (`io.c:1165`, bounded by Xen's hypervisor `guest_printk` rate limit), `create_console_log` (`io.c:436`, single 15-byte header write), `tools/xenstored/control.c:do_control_logfile` (`206-219`, dom0-only).

- **Optional features / parameters and Qubes defaults:**
  - `--log=all --timestamp=all --replace-escape`: enabled by default via `qubes-vmm-xen/1004-systemd-enable-xenconsoled-logging-by-default.patch`; `xen.logrotate` has no `size`/`maxsize`. Guest cannot change.

- **Ratings:**
  - `defect: medium` — Missing per-file log cap and unbuffered per-line `write()` syscall amplification (already submitted and declined in `qubes-vmm-xen#230`).
  - `trigger under Qubes defaults: high` — Trivially triggered by any unprivileged qube under Qubes defaults (marked duplicate — do not re-submit).
