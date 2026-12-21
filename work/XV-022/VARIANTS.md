# XV-022 variants

Four new locations came out of the variant searches for the leads that VERIFY.md does not refute. They come first, one block each, followed by the searches that were run and what each hit turned out to be. All searches used `xenidx.py` on r44 with `-k 12`, run on aws2 with `XENIDX_THREADS=4`. Their raw output is in `variants/` in this lane dir.

## LEAD V-022-01 | tools/console/daemon/io.c:234 | xenconsoled's log filter replaces only ESC, so other control bytes from a qube's console reach the dom0 log files

VERDICT V-022-01: needs-lab

**Code.** With `--replace-escape`, `write_all()` runs guest console bytes through `do_replace_escape()` before writing them to `/var/log/xen/console/guest-<name>.log` (io.c:229-239, 245-254). That function replaces only 0x1B. UTF-8 encoded C1 controls (`c2 9b` CSI, `c2 9d` OSC, `c2 90` DCS) and C0 controls other than ESC are written unchanged. The option is upstream code (commit `deb0e164de`, 2018, "xenconsole: add option to avoid escape sequences in log"), and Qubes patch 1004 turns it on in the unit file.

**Reach.** Any qube can write these bytes. They act on a dom0 terminal only when an administrator prints the log raw (`cat`, `tail -f`), which is how these logs are usually read.

**Relation to X44-0211-01.** It is the same ESC-only logic in different code, for the log file rather than xenconsole's stdout. EXP-U16 tested only the client path.

**What a test should observe.**
1. From a test qube, write `1b 5b 33 31 6d` and then `c2 9b 33 31 6d` to `/dev/hvc0`.
2. In dom0, dump the guest log with `xxd`. The first sequence should appear as `2e 5b 33 31 6d`, and the second should stay `c2 9b 33 31 6d`.
3. `cat` the log in dom0's default terminal, and watch whether the text after `c2 9b` changes colour (the terminal acting on a C1 CSI).

**Newer code.** dev-qubes and r43 are the same.

## LEAD V-022-02 | tools/libs/light/libxl_usb.c:167 | the USB controller `type` read can be NULL and goes on to strcasecmp()

VERDICT V-022-02: code-note

**Code.** `vusb_be_from_xs_libxl_type()` reads `type` with `libxl__xs_read_checked()` and passes the result to `libxl_usbctrl_type_from_string()` without a NULL check (libxl_usb.c:166-170). `libxl__usbctrl_from_xenstore()` does the same through `READ_SUBPATH` (719-737). A missing node gives NULL with success (libxl_xshelp.c:213-223), and the enum parser then compares it with `strcasecmp()`. This is the pattern of X44-0214-02.

**Reach.** The `/libxl/<domid>/device/vusb/...` tree is dom0's own, and Qubes doesn't use PVUSB (it attaches USB devices through its qrexec USB proxy). Only dom0 state can make the node go missing, so code-note.

## LEAD V-022-03 | tools/libs/light/libxl_vdispl.c:78 | a NULL connector `unique-id` is skipped, which leaves the node creatable by the frontend

VERDICT V-022-03: refuted

**Code.** `libxl__set_xenstore_vdispl()` adds `<i>/unique-id` to the read-only frontend entries with the value `connectors[i].unique_id` (libxl_vdispl.c:78-79). A NULL value is skipped (libxl_xshelp.c:60-73), exactly as in X44-0214-01.

**Why refuted for Qubes.** Qubes never creates vdispl devices: its libvirt template (`qubes-core-admin/templates/libvirt/xen.xml`) has none. xl fills `unique_id` when it parses a vdispl entry (xl_parse.c:839). This is an upstream note only, for API users who leave it unset.

## LEAD V-022-04 | tools/libs/light/libxl_disk.c:30 | the disk-eject watch reads a guest-writable node on every event

VERDICT V-022-04: refuted

**Code.** `disk_eject_xswatch_callback()` reads the frontend's `eject` node on every event (libxl_disk.c:21-40). A qube that floods that node would feed the same drain loop as X44-0213-01.

**Why refuted for Qubes.** The watch only exists after `libxl_evenable_disk_eject()`, and in the Xen tree only `xl create` calls that, for removable disks (tools/xl/xl_vmcontrol.c:1065). Qubes starts qubes through libvirt, and qubes-core-libvirt (`7f44946`) never calls it. The upstream libvirt sources aren't on the lab host, so I checked the libvirt side only through Qubes' patch set.

## Searches run, hits checked

| Lead | `similar` target | Queries (my wording) | Hits checked and result |
|---|---|---|---|
| X44-0208-01 | `sched.h:domain_tot_pages` | two counters guarded by a lock and subtracted without it; an unsigned difference of two such fields | `domain_adjust_tot_pages` asserts the lock, `domain_set_outstanding_pages` takes it, `arch_get_paging_mempool_size` and `hap_get_allocation` add rather than subtract, `dump_pageframe_info` is an unlocked caller of the same function (debug key), `assign_pages` is the writer. The queries returned atomics, rwlock helpers, the ACPI ERST subtract helpers and libxl `numa_cmpf`, none of the pattern. The other readers of this function are in VERIFY.md. No new location. |
| X44-0211-01 | `client/main.c:console_loop` | a filter that replaces only ESC in untrusted output for a terminal; guest console bytes copied to a dom0 terminal or log | `do_replace_escape` is new: **V-022-01**. `is_console_printable`, `hvm_print_line`, `guest_console_write` and `do_console_io` use an allow-list. `handle_tty_write` writes raw bytes to the PTY by design, since filtering is the client's job. The rest is xenconsoled plumbing. |
| X44-0211-02 | `client/main.c:main` | a switch case without `break` falling into the next case; an option that silently turns off a safety setting | The daemon's `main` has a `break` on every case (daemon/main.c:125-181). The query hits are hypervisor and xenstored command-line parsers (boot or dom0 only) and `*_disable` helpers, none guest-reachable. The same fallthrough in `xl_console.c:50-54` is part of C-04. No new location. |
| X44-0212-01 | `daemon/io.c:console_create_ring` | an error path that closes a handle and sets it to NULL while other code uses it unchecked; an event-channel notify on a handle that may be NULL | `handle_console_ring` checks for NULL (io.c:1129), and `handle_ring_read` and `buffer_append` run only with a handle. `console_close_evtchn` (942-948) leaves `local_port` set with a NULL handle, but runs only from `shutdown_domain`, and `handle_io` cleans that domain up in the same pass (1459-1463). `close_xgt_handle` and `libxenvchan_close` close at teardown with no later use. The Xen event-channel hits aren't the pattern. No new location. |
| X44-0212-02 | `daemon/io.c:maybe_add_console_evtchn_fd` | a poll timeout computed from a past deadline that never moves; a rate-limit counter reset only while the channel is enabled | `console_evtchn_unmask` is the other half of this lead. `libxl evtchn_fd_callback` and xenstored `check_event_timeout` advance their own state. The scheduler poll, viridian timers, `irq_ratelimit_*` and `printk_ratelimit` hits advance their deadlines in their own paths. No new location. |
| X44-0212-03 | `daemon/io.c:handle_io` | a pollfd index kept from an earlier `poll()` and read after the next one; a loop that continues on timeout or EINTR before resetting per-fd state | libxl `afterpoll_check_fd` checks both `slot < nfds` and `fds[slot].fd == fd`. xenstored `initialize_fds` and `handle_special_fds` set the index of every socket connection on each pass. No new location. |
| X44-0212-05 | `daemon/io.c:write_with_timestamp` | a static flag holding per-file state shared by every guest log; per-domain state kept in one global | Xen's console `printk_start_of_line` and xenstored `trace_io` serve a single output each. The other statics in io.c (`log_time_hv_needts`, the buffer in `handle_hv_logs`) serve the single hypervisor log. The query hits (log dirty, domain state) are unrelated. No new location. |
| X44-0212-06 | `daemon/io.c:buffer_append` | guest output appended to a dom0 log without a size limit; one timestamped write per line | `handle_hv_logs` handles the hypervisor log, `create_console_log` writes one header, the libxl QEMU logfile and xenstored `do_control_logfile` are dom0 only. Stub-domain console logs go through the same `buffer_append` and are covered by advisory 60. No new location. |
| X44-0213-01 | `libxl_aoutils.c:xswait_xswatch_callback` | a watch callback that reads the watched node on every event while the guest can write it; an event loop that drains everything and keeps all allocations until the end | `watchfd_callback` is already LEAD X44-0229-01 (lane XF44-0229). `disk_eject_xswatch_callback` is new: **V-022-04**. `spawn_watch_event` and `stubdom_xswait_cb` watch device-model state at start, before the guest runs. `console_xswait_callback` watches the dom0-owned tty path, `backend_watch_callback` serves only `xl devd` in driver domains, and `suspend_common_wait_guest_watch` watches `@releaseDomain`. The evtchn drain loop is X44-0229-02. |
| X44-0213-02 | `libxl_aoutils.c:libxl__async_exec_start` | a timeout registered before `fork()` and left registered when it fails; an error path that returns without undoing an earlier registration | The `async_exec_*` helpers are the same machinery, and `libxl__spawn_spawn` cleans up through `spawn_cleanup`. Other timer users clean up in their done paths: `set_vcpuonline` (libxl_domain.c:1944-1950, deregistered at 2166), retrieve-configuration (2406-2414), the suspend paths (libxl_dom_suspend.c:261, 389) and `device_qemu_timeout` (libxl_device.c:1078). The other `async_exec_start` callers (COLO, Remus, netbuffer, DRBD) aren't used by Qubes. No new location. |
| X44-0214-01 | `libxl_console.c:libxl__device_console_add` | a read-only xenstore key not written when its value is NULL, so the guest can create it; a backend reading configuration from a frontend directory the guest owns | I also grepped every `ro_front` value in tools/libs/light. vuart uses a read-only directory and always sets its values (libxl_console.c:413-420). nic always sets `mtu`. A console `name` is added only when set, and libxl reads names from `/libxl`, not from the frontend. vdispl `unique-id` is new: **V-022-03**. Channel consoles set `output` to "pty" or a chardev (libxl_console.c:462-470). |
| X44-0214-02 | `libxl_console.c:libxl__device_channel_from_xenstore` | a xenstore read that returns NULL for a missing node passed to `strcmp()` unchecked; an optional xenstore value used as a string without an existence check | I also grepped every `libxl__xs_read_checked` call in tools/libs/light. All check the result except `libxl_usb.c:167` and `:736`, which are new: **V-022-02**. The nic, disk and pci readers check, and `libxl_create.c:2324` and `:2333` use `? :`. |
