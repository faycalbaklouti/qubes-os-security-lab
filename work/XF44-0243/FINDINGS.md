# Leads for X44-0243 (`tools/libs/light/libxl_qmp.c:1500-1988`)

## LEAD X44-0243-01 | tools/libs/light/libxl_qmp.c:1809 | qmp_ev_handle_message accepts replies before ev->tx_buf or ev->msg is sent, hitting assert(!ev->tx_buf)

- **Path from attacker to line:**
  1. Compromised QEMU inside an HVM qube's PV64 Linux stub domain writes crafted QMP JSON lines to its `qmp-vchan` channel, which dom0's `vchan-socket-proxy` (`libxl_dm.c:2393-2450`, `tools/vchan/vchan-socket-proxy.c:294-365`) forwards verbatim to `/var/run/xen/qmp-libxl-<domid>`.
  2. Any dom0 `libxl` operation using `libxl__ev_qmp_send` (e.g., `libxl__device_pci_add` -> `do_pci_add` -> `pci_add_qmp_device_add` at `libxl_pci.c:1085-1149`, `pci_remove_qmp_device_del` at `libxl_pci.c:1930`, `libxl_cdrom_insert` at `libxl_disk.c:1069`, `libxl_retrieve_domain_configuration` at `libxl_domain.c:2413`, `libxl_set_vcpuonline` at `libxl_domain.c:1949`, `libxl_qemu_monitor_command` at `libxl_qmp.c:981`) calls `libxl__ev_qmp_send` (`libxl_qmp.c:1928`) -> `qmp_ev_connect` (`libxl_qmp.c:1324`) -> `qmp_ev_lock_aquired` (`libxl_qmp.c:1362`), connecting to `/var/run/xen/qmp-libxl-<domid>` and registering `qmp_ev_fd_callback` (`libxl_qmp.c:1393-1394`).
  3. On `POLLIN`, `libxl_osevent_occurred_fd` (`libxl_event.c:1505`) -> `fd_occurs` (`libxl_event.c:1378`) -> `qmp_ev_fd_callback` (`libxl_qmp.c:1477`) -> `qmp_ev_callback_readable` (`libxl_qmp.c:1569`) loops over buffered messages calling `qmp_ev_get_next_msg` (`libxl_qmp.c:1595`) and `qmp_ev_handle_message` (`libxl_qmp.c:1602`).
  4. On the subsequent `POLLOUT`, `qmp_ev_fd_callback` (`libxl_qmp.c:1471`) calls `qmp_ev_callback_writable` (`libxl_qmp.c:1501`), reaching `assert(!ev->tx_buf)` at `libxl_qmp.c:1514`.

- **What the attacker controls and what goes wrong:**
  The stub domain controls the exact byte stream and message timing on the QMP socket. `libxl__ev_qmp_init` (`libxl_qmp.c:1906`) initializes `ev->next_id` to a fixed constant (`0x786c7100` = `2020372736`). `libxl__ev_qmp_send` (`libxl_qmp.c:1951`) sets `ev->msg_id = ev->next_id++` (`0x786c7100`) and queues the caller's command in `ev->msg`. When the QMP greeting arrives, `qmp_ev_handle_message` (`libxl_qmp.c:1759-1769`) sets `ev->id = ev->next_id++` (`0x786c7101` = `2020372737`), stores the `qmp_capabilities` command in `ev->tx_buf`, and enters `qmp_state_capability_negotiation`.

  In `qmp_ev_handle_message` (`libxl_qmp.c:1800-1834`):
  ```c
          id = libxl__json_object_get_integer(o);

          if (id != ev->id) {
              LOGD(ERROR, ev->domid,
                   "Message from QEMU with unexpected id %d: %s",
                   id, JSON(resp));
              return ERROR_PROTOCOL_ERROR_QMP;
          }

          switch (ev->state) {
          case qmp_state_capability_negotiation:
              if (type != LIBXL__QMP_MESSAGE_TYPE_RETURN) {
                  LOGD(ERROR, ev->domid,
                       "Error during capability negotiation: %s",
                       JSON(resp));
                  return ERROR_PROTOCOL_ERROR_QMP;
              }
              qmp_ev_set_state(gc, ev, qmp_state_waiting_reply);
              return 0;
          case qmp_state_waiting_reply:
              if (type == LIBXL__QMP_MESSAGE_TYPE_RETURN) {
                  response = libxl__json_map_get("return", resp, JSON_ANY);
                  rc = 0;
              } else {
                  /* error message */
                  response = NULL;
                  rc = qmp_ev_parse_error_messages(egc, ev, resp);
              }
              qmp_ev_set_state(gc, ev, qmp_state_connected);
              ev->callback(egc, ev, response, rc); /* must be last */
              return 1;
  ```
  And in `qmp_ev_callback_writable` (`libxl_qmp.c:1512-1522`):
  ```c
      if (ev->state == qmp_state_waiting_reply) {
          if (ev->msg) {
              assert(!ev->tx_buf);
              ev->tx_buf = ev->msg;
              ev->tx_buf_len = strlen(ev->msg);
              ev->tx_buf_off = 0;
              ev->id = ev->msg_id;
              ev->msg = NULL;
              ev->msg_id = 0;
          }
      }
  ```
  And in `libxl__ev_qmp_send` (`libxl_qmp.c:1951-1961`):
  ```c
      ev->msg_id = ev->next_id++;
      ev->msg = qmp_prepare_cmd(gc, cmd, args, ev->msg_id);
      ...
      if (ev->state == qmp_state_connected) {
          qmp_ev_set_state(gc, ev, qmp_state_waiting_reply);
      }
  ```
  Missing checks: `qmp_ev_handle_message` never checks that `ev->tx_buf == NULL` before accepting a reply in `capability_negotiation` or `waiting_reply`, never checks that `ev->msg == NULL` in `waiting_reply`, and neither `qmp_ev_handle_message` nor `libxl__ev_qmp_send` clears stale `ev->id` across state transitions.

  Consequences:
  - `shown`: If the peer sends the QMP greeting followed immediately by a `return` message with `id` = `2020372737` (`0x786c7101`) in the same read, `qmp_ev_callback_readable`'s inner loop processes both messages before `qmp_ev_callback_writable` runs. The second message transitions `ev->state` from `qmp_state_capability_negotiation` to `qmp_state_waiting_reply` while `ev->tx_buf` still points to the unsent `qmp_capabilities` string and `ev->msg` still points to the caller's command. On the next `POLLOUT`, `qmp_ev_callback_writable` hits `assert(!ev->tx_buf)` at line 1514, aborting (`SIGABRT`) the dom0 process (`libvirtd`/`virtxend` or `xl`).
  - `shown`: If the peer pipelines a third message with the same `id` (`2020372737`) in the same read, `qmp_ev_handle_message` accepts it in `qmp_state_waiting_reply` (because `ev->id` was never updated from `ev->msg_id`), transitions to `qmp_state_connected`, and invokes `ev->callback` with spoofed data before the caller's command was ever sent, leaving both `ev->tx_buf` and `ev->msg` non-NULL (a subsequent `libxl__ev_qmp_send` then aborts on `assert(!ev->tx_buf)` at line 1514).
  - `shown`: The same stale-ID and unsent-`tx_buf` defect occurs after `libxl__ev_qmp_send` transitions `connected -> waiting_reply` (`1959-1961`) while `ev->id` still holds the previous command's ID (if `POLLIN` runs before `POLLOUT`), or during a partial write / `EWOULDBLOCK` / `ERROR_NOT_READY` in `qmp_ev_callback_writable` (`1539, 1552`) where `ev->id` is already set while `ev->tx_buf` remains non-NULL.

- **Preconditions under Qubes defaults:**
  - Domain type: any HVM qube with a PV64 Linux stub domain (the default for `sys-net`, `sys-usb`, and any HVM qube in Qubes OS). PVH qubes have no QEMU device model and cannot reach this path.
  - Attacker position: code execution inside the stub domain (compromised QEMU/stubdom, in threat model).
  - Build config: `qubes-vmm-xen/xen.spec.in` does not define `NDEBUG`, so `assert()` aborts at runtime in `libxenlight.so`.
  - XSM: off by default; does not apply to dom0 userspace `libxl` <-> `vchan-socket-proxy` QMP sockets.
  - Trigger operation: any dom0 `libxl__ev_qmp_send` call to that domain (including automatic PCI attach on startup of `sys-net`/`sys-usb` via `libxl__add_pcidevs` -> `do_pci_add` at `libxl_pci.c:1085-1149,1746,1814`, PCI detach at `libxl_pci.c:1930`, CDROM insert at `libxl_disk.c:1069`, domain config query at `libxl_domain.c:2413`, or `xl qemu-monitor-command`).
  - Not established: whether `libvirtd`/`virtxend` automatically restarts cleanly after `SIGABRT` under systemd and what in-flight Qubes admin state is lost on crash.

- **Decisive observation for a lab test:**
  Connect dom0 `libxl` (`libvirtd` or `xl`) to an HVM stub domain whose QMP peer sends a greeting followed immediately in the same write by a `return` object carrying `id` `2020372737`. Observe dom0 `libxl` aborting with `libxl_qmp.c:1514: qmp_ev_callback_writable: Assertion '!ev->tx_buf' failed` (`SIGABRT`), whereas a fixed client logs a QMP protocol error and returns an error to the caller without aborting.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47`, `git log -L 1501,1980:tools/libs/light/libxl_qmp.c`): unpatched; last commit touching these functions is `5a870b02cb` ("libxl_qmp: Have a lock for QMP socket access"), originally introduced in `a40e753fa1`.
  - `xsa-history.tsv`: lists `XSA-131` and `XSA-258` for `libxl_qmp.c` (neither relates to `libxl__ev_qmp` state transitions).
  - Tracker `/srv/qubes-lab/tracker`: **already recorded in an unsubmitted kit** (`work/XK-e2e2/kits/xen-libxl-qmp-early-reply/0001-libxl-reject-QMP-replies-to-commands-not-yet-sent.patch` and `work/H2-public-fixes/kits/xen-libxl-qmp-early-reply/`), which tested the exact `assert(!ev->tx_buf)` crash against a local fake QMP server in dom0. Not present in `/srv/qubes-lab/tracker/docs/submissions.md` (not yet submitted upstream).

- **Comparison with `r43`:**
  Identical code (`r43` `tools/libs/light/libxl_qmp.c:1448-1935` has zero diff against `r44` lines `1501-1988`; `assert(!ev->tx_buf)` is at `r43` line `1461`, `qmp_ev_handle_message` at `1646-1798`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_qmp.c:qmp_ev_handle_message -k 10`: checked #2 `qmp_handle_response` (`232-287`, legacy synchronous QMP client; uses a callback list populated by `qmp_send_prepare` before synchronous `write`, no `tx_buf`/`assert(!ev->tx_buf)` state machine), #3 `qmp_ev_parse_error_messages` (`1853-1895`, in chunk), #5 `libxl__ev_qmp_send` (`1928-1968`, in chunk, shares stale `ev->id` window at `1959-1961`).
  - `xenidx.py similar r44:tools/libs/light/libxl_qmp.c:libxl__ev_qmp_send -k 10`: checked #2 `qmp_send` (`610-633`) and #7 `qmp_synchronous_send` (`635-664`) (synchronous write before read, no async `tx_buf` assertion).
  - `xenidx.py query --tree r44 "event callback accepts reply message before pending write buffer is transmitted and hits assertion" -k 10`: #1 `qmp_ev_callback_writable` (`1501-1567`); #5 `tools/xenstored/core.c:send_reply` (`1076-1124`, server-side reply queue, not a client awaiting replies); remaining hits are hypervisor event-channel/SVM/HVM pending-event checks, unrelated.

- **Optional features, modes, and parameters:**
  - `virt_mode == "hvm"`: Qubes default is `hvm` for any qube with assigned PCI devices (`qubes-core-admin/qubes/vm/qubesvm.py:261-263`, e.g. `sys-net`, `sys-usb`) and `pvh` for regular AppVMs (`qubesvm.py:268`). Guest cannot change it.
  - `linux-stubdom`: Qubes default is `True` (`qubes-core-admin/templates/libvirt/xen.xml:196`), selecting `type="stubdom-linux"` and spawning `vchan-socket-proxy` (`libxl_dm.c:2381,2393-2450`). Guest cannot change it.
  - `NDEBUG` (assertions enabled): unset in `qubes-vmm-xen/xen.spec.in:418-491`. Guest cannot change it.

- **Ratings:**
  - `defect: high` — missing state-machine precondition check deterministically violates `assert(!ev->tx_buf)` and aborts the dom0 `libxl` process, or accepts spoofed replies for unsent commands.
  - `trigger under Qubes defaults: high` — deterministically reachable in a single packet from a compromised stub domain (such as `sys-net` or `sys-usb`) during routine QMP operations (PCI attach/detach, CDROM, domain config query).

---

## LEAD X44-0243-02 | tools/libs/light/libxl_qmp.c:1590 | qmp_ev_callback_readable loops unboundedly under CTX_LOCK with O(N^2) memmove per buffered message

- **Path from attacker to line:**
  1. Compromised QEMU inside an HVM stub domain writes a continuous stream of CRLF-terminated QMP event objects (e.g., `{"event":"X"}\r\n`) to its `qmp-vchan`, forwarded by dom0 `vchan-socket-proxy` (`tools/vchan/vchan-socket-proxy.c:294-365`) to `/var/run/xen/qmp-libxl-<domid>`.
  2. When dom0 `libxl` opens a QMP connection (`libxl__ev_qmp_send` -> `qmp_ev_connect` -> `qmp_ev_lock_aquired`, `libxl_qmp.c:1393-1394`), `ev->efd` is registered with `POLLIN` in all connected states (`connecting`, `capability_negotiation`, `waiting_reply`, and `connected`, `libxl_qmp.c:1233`).
  3. On `POLLIN`, `libxl_osevent_occurred_fd` (`libxl_event.c:1505-1519`) acquires the global `CTX_LOCK` mutex (`libxl_event.c:1509`) and calls `fd_occurs` (`libxl_event.c:1378`) -> `qmp_ev_fd_callback` (`libxl_qmp.c:1477`) -> `qmp_ev_callback_readable` (`libxl_qmp.c:1569`), entering the unbounded loop at `libxl_qmp.c:1590` and calling `qmp_ev_get_next_msg` (`libxl_qmp.c:1595` -> `1686`) and `qmp_ev_handle_message` (`libxl_qmp.c:1602` -> `1837-1839`).

- **What the attacker controls and what goes wrong:**
  The stub domain controls the rate, size, and content of QMP messages arriving on the socket. In `qmp_ev_callback_readable` (`libxl_qmp.c:1590-1643`):
  ```c
      while (1) {
          while (1) {
              libxl__json_object *o = NULL;

              /* parse rx buffer to find one json object */
              rc = qmp_ev_get_next_msg(egc, ev, &o);
              if (rc == ERROR_NOTFOUND)
                  break;
              else if (rc)
                  return rc;

              /* Must be last and return when the user callback is called */
              rc = qmp_ev_handle_message(egc, ev, o);
              if (rc)
                  /* returns both rc values -ERROR_* and 1 */
                  return rc;
          }
          ...
          r = read(fd, ev->rx_buf + ev->rx_buf_used,
                   ev->rx_buf_size - ev->rx_buf_used);
          if (r < 0) {
              if (errno == EINTR)
                  continue;
              if (errno == EWOULDBLOCK)
                  break;
  ```
  In `qmp_ev_handle_message` (`libxl_qmp.c:1837-1839`):
  ```c
      case LIBXL__QMP_MESSAGE_TYPE_EVENT:
          /* Events are ignored */
          return 0;
  ```
  And in `qmp_ev_get_next_msg` (`libxl_qmp.c:1685-1686`):
  ```c
      ev->rx_buf_used -= len;
      memmove(ev->rx_buf, ev->rx_buf + len, ev->rx_buf_used);
  ```
  There is no cap on the number of messages processed, bytes read, or loop iterations per `POLLIN` callback.

  Consequences:
  - `shown`: As long as the stub domain keeps supplying valid `LIBXL__QMP_MESSAGE_TYPE_EVENT` frames so `read()` never sees `EWOULDBLOCK`, `qmp_ev_callback_readable` never returns. Because `libxl_osevent_occurred_fd` (`libxl_event.c:1509,1519`) holds `CTX_LOCK` across the callback, `CTX_LOCK` is never released, no `libxl__ev_time` timeout (such as `LIBXL_QMP_CMD_TIMEOUT` in `libxl_pci.c:1090,1924`, `libxl_usb.c:490`, or `libxl_dm.c:3163`) can ever fire, and all other `libxl` calls on the shared `libxl_ctx` in dom0 `libvirtd`/`virtxend` block indefinitely (freezing VM management for all qubes on the host).
  - `shown`: Even for a single buffered `~1 MiB` burst (`QMP_MAX_SIZE_RX_BUF = 1048576`, `rx_buf_size` up to `1044480`) of short event messages (e.g. 14-byte `{"event":""}\r\n` -> ~74,600 messages), `qmp_ev_get_next_msg:1686` executes `memmove` over the entire unread suffix after every single message (~39 GiB of memory copied in one callback under `CTX_LOCK`).
  - `shown`: Combined with `X44-0243-03`, every event processed inside the non-returning loop also allocates permanently on `ev->ao->gc` (and runs `libxl__ptr_add` linear scans), driving CPU usage to 100% and exhausting dom0 memory until `libxl__alloc_failed()` aborts the process.

- **Preconditions under Qubes defaults:**
  - Same domain type and QMP reachability as `X44-0243-01`: any HVM qube with a Linux stub domain (`sys-net`, `sys-usb`, HVM AppVMs/StandaloneVMs), compromised stub domain / QEMU, and any dom0 `libxl__ev_qmp` operation to that domain.
  - Because `qmp_ev_callback_readable` never returns while the stream is active, caller timeouts (`LIBXL_QMP_CMD_TIMEOUT = 10s`) do not mitigate the hang.
  - Not established: exact sustained throughput of `vchan-socket-proxy` on live Qubes 4.3/4.4 hardware needed to keep the Unix socket non-empty against `qmp_ev_callback_readable`, though each message undergoes `yajl_parse` + `libxl__ptr_add` + `memmove` in dom0, making the consumer much slower than the vchan producer.

- **Decisive observation for a lab test:**
  While dom0 `libvirtd` or `xl` executes any `libxl__ev_qmp_send` call against an HVM stub domain, have the stub domain's QMP peer continuously emit short `{"event":"a"}\r\n` lines over `qmp-vchan` without sending a command reply. Observe that `qmp_ev_callback_readable` never returns, the 10-second `LIBXL_QMP_CMD_TIMEOUT` does not trigger, and a concurrent `virsh`/`qvm-*` `libxl` call on another unrelated qube blocks indefinitely waiting for `CTX_LOCK`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47`, `git log -L 1569,1646:tools/libs/light/libxl_qmp.c`): unpatched; unchanged since `a40e753fa1`.
  - `xsa-history.tsv`: lists `XSA-131`, `XSA-258` (unrelated).
  - Tracker `/srv/qubes-lab/tracker`: no entry for `qmp_ev_callback_readable` starvation or `qmp_ev_get_next_msg` O(N^2) `memmove` (`audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:223` noted only `QMP_MAX_SIZE_RX_BUF = 1 MiB` and `memmem` and did not identify this defect); not in `docs/submissions.md`.

- **Comparison with `r43`:**
  Identical code (`r43` `tools/libs/light/libxl_qmp.c:1516-1593` and `1597-1640`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_qmp.c:qmp_ev_callback_readable -k 10`: checked #4 `qmp_next` (`396-482`, legacy synchronous QMP client; also loops on `select`/`read` and ignores `LIBXL__QMP_MESSAGE_TYPE_EVENT` in `qmp_handle_response`, though its `select()` timeout resets on each event, enabling infinite wait across `qmp_synchronous_send` too — not reached by Qubes default `ev_qmp` paths).
  - `xenidx.py query --tree r44 "nonblocking fd readable callback loops reading and parsing messages from peer until EWOULDBLOCK without iteration limit or freeing parsed memory" -k 10`: #1 `qmp_ev_callback_readable`; checked #7 `libxl_event.c:evtchn_fd_callback` (`893-942`, reads event channel ports); checked #9 `tools/vchan/vchan-socket-proxy.c:data_loop` (`294-407`, dedicated per-VM process, one `read()` per `select()` iteration); checked #10 `tools/libs/light/libxl_aoutils.c:datacopier_readable` (`214-315`, also loops `for (;;)` until `EWOULDBLOCK` under `CTX_LOCK` with bounded `NOGC` ring eviction, used for dom0 child pipes/migration streams rather than stubdom QMP).

- **Optional features, modes, and parameters:**
  - `virt_mode == "hvm"` and `linux-stubdom == True`: same Qubes defaults as `X44-0243-01` (`qubes-core-admin/qubes/vm/qubesvm.py:261-263`, `templates/libvirt/xen.xml:196`). Guest cannot change them.

- **Ratings:**
  - `defect: high` — unbounded `while (1)` read/parse loop plus O(N^2) `memmove` inside a `CTX_LOCK`-holding event callback allows an untrusted peer to starve the entire dom0 `libxl` event loop and bypass caller timeouts.
  - `trigger under Qubes defaults: high` — reachable from any compromised HVM stub domain (`sys-net`, `sys-usb`, HVM qubes) whenever dom0 initiates a QMP call.

---

## LEAD X44-0243-03 | tools/libs/light/libxl_qmp.c:1678 | qmp_ev_get_next_msg allocates every parsed QMP message on ev->ao->gc with O(M^2) libxl__ptr_add scan and no per-message free

- **Path from attacker to line:**
  1. Compromised QEMU in an HVM stub domain sends one or more `< 1 MiB` QMP JSON messages (for example `LIBXL__QMP_MESSAGE_TYPE_EVENT` objects containing large JSON arrays) over `qmp-vchan` -> dom0 `vchan-socket-proxy` -> `/var/run/xen/qmp-libxl-<domid>`.
  2. `libxl_osevent_occurred_fd` (`libxl_event.c:1509`, holding `CTX_LOCK`) -> `fd_occurs` (`libxl_event.c:1378`) -> `qmp_ev_fd_callback` (`libxl_qmp.c:1477`) -> `qmp_ev_callback_readable` (`libxl_qmp.c:1595`) -> `qmp_ev_get_next_msg` (`libxl_qmp.c:1650-1693`).
  3. `qmp_ev_get_next_msg` calls `libxl__json_parse(gc, ev->rx_buf)` (`libxl_qmp.c:1678`) with `gc = libxl__ao_inprogress_gc(ev->ao)` (`STATE_AO_GC(ev->ao)` at `1658`) -> `yajl_parse` (`libxl_json.c:1393`) -> `json_callback_*` -> `libxl__json_object_alloc` (`libxl_json.c:724-742`) -> `libxl__zalloc(gc, ...)` & `flexarray_make(gc, 1, 1)` (`flexarray.c:27-39`) -> `libxl__ptr_add(gc, ptr)` (`libxl_internal.c:45-74`).

- **What the attacker controls and what goes wrong:**
  The stub domain controls the JSON structure and number of QMP messages within the `1 MiB` per-message `QMP_MAX_SIZE_RX_BUF` limit. In `qmp_ev_get_next_msg` (`libxl_qmp.c:1650-1683`):
  ```c
  static int qmp_ev_get_next_msg(libxl__egc *egc, libxl__ev_qmp *ev,
                                 libxl__json_object **o_r)
  {
      STATE_AO_GC(ev->ao);
      ...
      ev->rx_buf[len - eoml] = '\0';
      o = libxl__json_parse(gc, ev->rx_buf);
  ```
  Although `qmp_ev_get_next_msg` receives `egc`, it uses `STATE_AO_GC(ev->ao)`, attaching every allocation inside `libxl__json_parse` to the long-lived `ev->ao->gc` (which is only freed when the entire `libxl__ao` completes), rather than parsing with `NOGC` and freeing ignored objects via `libxl__json_object_free`. Meanwhile `libxl__ptr_add` (`libxl_internal.c:56-66`) linearly scans `gc->alloc_ptrs` from index 0 on every allocation:
  ```c
      for (i = 0; i < gc->alloc_maxsize; i++) {
          if (!gc->alloc_ptrs[i]) {
              gc->alloc_ptrs[i] = ptr;
              return;
          }
      }
      int new_maxsize = gc->alloc_maxsize * 2 + 25;
      assert(new_maxsize < INT_MAX / sizeof(void*) / 2);
      gc->alloc_ptrs = realloc(gc->alloc_ptrs, new_maxsize * sizeof(void *));
      if (!gc->alloc_ptrs)
          libxl__alloc_failed(CTX, __func__, new_maxsize, sizeof(void*));
  ```
  And `libxl__json_object_alloc` (`libxl_json.c:729-739`) + `flexarray_make` (`flexarray.c:31,36`) allocate 1 GC-tracked heap pointer per scalar JSON element (`0`, `null`, `true`) and 3 GC-tracked heap pointers per empty array `[]` (`libxl__json_object`, `flexarray_t`, and `array->data`).

  Consequences (independent of `X44-0243-02`, even if the peer pauses between messages so `read()` returns `EWOULDBLOCK`):
  - `shown`: **Single-message quadratic CPU DoS under `CTX_LOCK`**: one `< 1 MiB` JSON message containing ~348,000 `[]` elements (~1,044,000 `ao->gc` allocations) causes `libxl__ptr_add` to scan `0..k-1` on each insertion (`M*(M-1)/2 ≈ 5.45 * 10^11` loop iterations) inside a single `qmp_ev_get_next_msg` call while holding `CTX_LOCK`, freezing dom0 `libvirtd`/`virtxend` for minutes from a single message (far exceeding any 10-second `LIBXL_QMP_CMD_TIMEOUT`, which cannot fire while `CTX_LOCK` is held).
  - `shown`: **Unbounded dom0 memory exhaustion / `abort()`**: every `LIBXL__QMP_MESSAGE_TYPE_EVENT` message parsed by `qmp_ev_get_next_msg` is ignored by `qmp_ev_handle_message` (`1837-1839`) without freeing `o`, remaining pinned on `ev->ao->gc` for the entire lifetime of the `ao` (indefinitely on callers with no timeout such as `libxl_qemu_monitor_command` at `libxl_qmp.c:959-985`, or across multiple `POLLIN` wakeups during any active QMP operation, including `pci_remove_qmp_query_cb` retries at `libxl_pci.c:1994` which also leave prior `ev->rx_buf` allocations on `ao->gc`). Repeated large-array events amplify wire bytes into tens of MiB of dom0 heap per 1 MiB message until `libxl__alloc_failed()` calls `abort()` (`libxl_internal.c:39`), `libxl__ptr_add` hits `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` (`libxl_internal.c:63`), or the dom0 OOM killer terminates `libvirtd`/dom0 services.

- **Preconditions under Qubes defaults:**
  - Same domain type and QMP reachability as `X44-0243-01`: any HVM qube with a Linux stub domain (`sys-net`, `sys-usb`, HVM AppVMs/StandaloneVMs), compromised stub domain / QEMU, and any dom0 `libxl__ev_qmp` call.
  - Confirmed via `meta/r44/tools/dwarf-functions.tsv` that Qubes `libxenlight.so` is compiled with `USE_LIBYAJL_PARSER` (`json_callback_start_array`, `libxl__json_object_alloc`, `libxl__json_parse`).
  - Not established: exact wall-clock freeze duration on dom0 bare-metal hardware for a 1 MiB array-of-empty-arrays message (depends on CPU clock and L3 cache bandwidth; `5.45 * 10^11` pointer reads across a multi-megabyte `alloc_ptrs` array is on the order of several minutes).

- **Decisive observation for a lab test:**
  During a dom0 QMP call to an HVM stub domain, have the stub domain QMP peer send a single `< 1 MiB` CRLF-terminated JSON event object containing tens/hundreds of thousands of empty arrays `[]` (or repeated medium event messages across pauses). Observe `libvirtd`/`xl` RSS growing monotonically without dropping after each event is ignored, and CPU pegging at 100% inside `libxl__ptr_add` (holding `CTX_LOCK` and blocking unrelated `libxl` calls) until OOM/`libxl__alloc_failed()` `SIGABRT`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47`, `git log -L 1650,1693:tools/libs/light/libxl_qmp.c`): unpatched; unchanged since `a40e753fa1`.
  - `xsa-history.tsv`: lists `XSA-131`, `XSA-258` (unrelated).
  - Tracker `/srv/qubes-lab/tracker`: no entry for `qmp_ev_get_next_msg` `ao->gc` retention or `libxl__ptr_add` quadratic CPU amplification; not in `docs/submissions.md`.

- **Comparison with `r43`:**
  Identical code (`r43` `tools/libs/light/libxl_qmp.c:1597-1640`, `libxl_internal.c:45-74`, `libxl_json.c:724-742`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_qmp.c:qmp_ev_get_next_msg -k 10`: checked #4 `qmp_next` (`libxl_qmp.c:396-482`, legacy synchronous QMP client; same variant — parses every incoming message via `libxl__json_parse(gc, s)` on the caller's single `GC_INIT` `gc` inside a `do { ... } while` loop without freeing ignored events, though not used by default Qubes `ev_qmp` paths).
  - `xenidx.py query --tree r44 "parse JSON messages from untrusted peer allocating objects on long-lived gc without freeing ignored messages" -k 10`: #2 `qmp_ev_get_next_msg`; checked #3 `libxl_json.c:libxl__object_from_json` (`1618-1646`, creates and frees a local `GC_INIT`/`GC_FREE` for a single dom0-sourced JSON string, not untrusted streaming); checked #7 `libxl_json.c:libxl__json_object_free` (`785-826`, already supports freeing `NOGC`-allocated JSON trees).

- **Optional features, modes, and parameters:**
  - `virt_mode == "hvm"` and `linux-stubdom == True`: same Qubes defaults as `X44-0243-01` (`qubes-core-admin/qubes/vm/qubesvm.py:261-263`, `templates/libvirt/xen.xml:196`). Guest cannot change them.
  - `USE_LIBYAJL_PARSER` / `libxl__json_object_alloc`: enabled in Qubes `r44` build (`meta/r44/tools/dwarf-functions.tsv`; note the `USE_LIBJSONC_PARSER` path also invokes the exact same `json_callback_*` -> `libxl__json_object_alloc(ctx->gc, ...)` via `jso_visiter` at `libxl_json.c:1299-1356`). Guest cannot change it.

- **Ratings:**
  - `defect: high` — allocating every parsed untrusted JSON message permanently on `ev->ao->gc` (with O(M^2) `libxl__ptr_add` linear scans) causes multi-minute `CTX_LOCK` CPU lockup from a single `< 1 MiB` message and unbounded dom0 memory growth ending in `abort()` / OOM.
  - `trigger under Qubes defaults: high` — reachable in a single `< 1 MiB` QMP event message from any compromised HVM stub domain (`sys-net`, `sys-usb`, HVM qubes) during any QMP call.

---

## LEAD X44-0243-04 | tools/libs/light/libxl_qmp.c:1970 | libxl__ev_qmp_dispose leaves queued ev->ei active on egc->ev_immediates and resets ev->rc to 0

- **Path from attacker to line:**
  1. Dom0 initiates a QMP command via `libxl__ev_qmp_send` (`libxl_qmp.c:1928`) on a disconnected `libxl__ev_qmp`.
  2. `libxl__ev_qmp_send` (`1945`) calls `qmp_ev_connect` (`1324`) -> `libxl__ev_slowlock_lock` (`1354`), which when uncontended synchronously invokes `qmp_ev_lock_aquired` (`1362`).
  3. If `connect()` to `/var/run/xen/qmp-libxl-<domid>` fails (`1384-1391`, e.g., `ECONNREFUSED` or `ENOENT` if the stub domain / `vchan-socket-proxy` closed or did not bind the socket), `qmp_ev_lock_aquired` jumps to `out:` (`1402-1411`), sets `ev->rc = rc`, sets `ev->ei.callback = lock_error_callback`, calls `libxl__ev_immediate_register(egc, &ev->ei)` (inserting `&ev->ei` into `egc->ev_immediates`), and returns; `qmp_ev_connect` then returns `0` (`1356`).
  4. If a subsequent error in the same `egc` calls `libxl__ev_qmp_dispose(gc, ev)` — either inside `libxl__ev_qmp_send` at `1953-1966` (`!ev->msg` if `qmp_prepare_cmd` fails) or in a caller before `egc_run_callbacks` runs (e.g., `libxl_dm.c:2762-2767` or `3011-3017` -> `device_model_spawn_outcome` -> `dmss_dispose` -> `libxl__ev_qmp_dispose` if `libxl__spawn_spawn` fails) — `libxl__ev_qmp_dispose` (`1970-1980`) runs without removing `&ev->ei` from `egc->ev_immediates`.
  5. When the `egc` finishes, `egc_run_callbacks` (`libxl_event.c:1579-1584`) dequeues `ev->ei` and calls `lock_error_callback` (`libxl_qmp.c:1414-1427`).

- **What the attacker controls and what goes wrong:**
  A compromised stub domain can induce the initial `connect()` failure in step 3 (by exiting/closing `qmp-proxy`), queuing `ev->ei` on `egc->ev_immediates`. It does not directly control the secondary dom0 failure in step 4 (`qmp_prepare_cmd` failure or `libxl__spawn_spawn` failure).

  In `libxl__ev_qmp_dispose` (`libxl_qmp.c:1970-1980`) and `libxl__ev_qmp_init` (`libxl_qmp.c:1925`):
  ```c
  void libxl__ev_qmp_dispose(libxl__gc *gc, libxl__ev_qmp *ev)
      /* * -> disconnected */
  {
      LOGD(DEBUG, ev->domid, " ev %p", ev);

      libxl__ev_fd_deregister(gc, &ev->efd);
      libxl__carefd_close(ev->cfd);
      libxl__ev_slowlock_dispose(gc, &ev->lock);

      libxl__ev_qmp_init(ev);
  }
  ```
  And in `lock_error_callback` (`libxl_qmp.c:1414-1427`):
  ```c
  static void lock_error_callback(libxl__egc *egc, libxl__ev_immediate *ei)
      /* broken -> disconnected */
  {
      EGC_GC;
      libxl__ev_qmp *ev = CONTAINER_OF(ei, *ev, ei);

      int rc = ev->rc;

      /* On error, deallocate all private resources */
      libxl__ev_qmp_dispose(gc, ev);

      /* And tell libxl__ev_qmp user about the error */
      ev->callback(egc, ev, NULL, rc); /* must be last */
  }
  ```
  Consequences:
  - `shown`: `libxl__ev_qmp_dispose` does not deregister or suppress `ev->ei` (and `libxl__ev_immediate` has no cancel API), while `libxl__ev_qmp_init` (`1979 -> 1925`) resets `ev->rc = 0`. When `egc_run_callbacks` (`libxl_event.c:1579-1584`) drains `egc->ev_immediates`, `lock_error_callback` fires on the already-disposed `ev` and calls `ev->callback(egc, ev, NULL, 0)` (with spurious `rc == 0` and `response == NULL`) after the caller has already handled the error and initiated completion/cleanup of the `ao`, causing double completion (e.g., `assert(!ao->complete)` in `libxl__ao_complete`) or use-after-free if the caller freed the structure embedding `ev`.

- **Preconditions under Qubes defaults:**
  - Requires two conditions in the same `egc`: (1) `qmp_ev_lock_aquired` fails synchronously (e.g., QMP socket missing or `ECONNREFUSED`), AND (2) either `qmp_prepare_cmd` fails at `libxl_qmp.c:1953` (requires OOM or `yajl_gen` failure on dom0-generated args), or `libxl__spawn_spawn` fails after `libxl__ev_qmp_send` at `libxl_dm.c:2766`/`3016` (local dom0 QEMU path only; Qubes uses Linux stub domains, not local dom0 QEMU).
  - Checked all other `libxl__ev_qmp_send` callers (`libxl_pci.c`, `libxl_disk.c`, `libxl_domain.c`, `libxl_usb.c`, `libxl_dom_save.c`, `libxl_dom_suspend.c`, `libxl_qmp.c`): none call `libxl__ev_qmp_dispose` after `libxl__ev_qmp_send` returns `0` in the same `egc`.
  - Not established: whether any out-of-tree Qubes patch or future caller invokes `libxl__ev_qmp_dispose` after a `0` return from `libxl__ev_qmp_send` in the same `egc`.

- **Decisive observation for a lab test:**
  Force `connect()` to fail synchronously inside `qmp_ev_lock_aquired` (e.g., non-existent QMP socket path) and fail `qmp_prepare_cmd()` (or call `libxl__ev_qmp_dispose` before `CTX_UNLOCK_EGC_FREE`). Observe `lock_error_callback` still running during `egc_run_callbacks` and invoking `ev->callback(egc, ev, NULL, 0)` on the already-disposed `ev`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47`, `git log -L 1928,1980:tools/libs/light/libxl_qmp.c`): unpatched; `ev->ei` added in `5a870b02cb`.
  - `xsa-history.tsv`: lists `XSA-131`, `XSA-258` (unrelated).
  - Tracker `/srv/qubes-lab/tracker`: no entry for `libxl__ev_qmp_dispose` / `lock_error_callback` uncancelled `ev->ei`; not in `docs/submissions.md`.

- **Comparison with `r43`:**
  Identical code (`r43` `tools/libs/light/libxl_qmp.c:1875-1927` and `1361-1374`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_qmp.c:libxl__ev_qmp_dispose -k 10`: checked #2 `dmss_dispose` (`libxl_dm.c:1993-1997`, calls `libxl__ev_qmp_dispose` — exposes the `libxl_dm.c:2766/3016` local-DM path), #3 `dm_resume_dispose` (`libxl_dom_suspend.c:578-584`, calls `libxl__ev_qmp_dispose`), #8 `libxl__ev_slowlock_dispose` (`libxl_internal.c:795-799`, no `ev_immediate`).
  - `xenidx.py query --tree r44 "dispose function tears down event handle without cancelling pending immediate callback registered on egc" -k 10`: #3 `libxl__ev_qmp_dispose`, #6 `egc_run_callbacks`, #10 `lock_error_callback`. `grep -rn libxl__ev_immediate_register` confirms `libxl_qmp.c:1411` is the only caller of `libxl__ev_immediate_register` in the entire `r44` tree (no other variants exist).

- **Optional features, modes, and parameters:**
  - Local dom0 QEMU path (`libxl_dm.c:2762,3011`): off by default in Qubes (`linux-stubdom=True`, `qubes-core-admin/templates/libvirt/xen.xml:196`). Guest cannot change it.
  - `libxl__ev_qmp_send:1953` path: reachable on any HVM stub-domain QMP call (`virt_mode == "hvm"`, `linux-stubdom == True`), but additionally requires `qmp_prepare_cmd` to fail (dom0 OOM / `yajl_gen` failure), which the guest does not control.

- **Ratings:**
  - `defect: medium` — clear lifecycle/error-path bug violating the `libxl__ev_qmp_dispose` contract (disposed handle still fires `ev->callback` with clobbered `rc == 0`).
  - `trigger under Qubes defaults: low` — stub domain can force `connect()` failure, but the secondary same-`egc` disposal requires a concurrent dom0 `qmp_prepare_cmd` failure (OOM) or local-DM spawn failure not used under Qubes stub-domain defaults.
