VERDICT X44-0207-01: refuted
VERDICT X44-0207-02: refuted
VERDICT X44-0208-01: code-note
VERDICT X44-0211-01: duplicate tracker work/EXP-U16/SUMMARY.md:16 (patch 1009 filter lets `c2 9b` through, shown live on perf2bm; draft fix in advisory 08-LOW, commit aca3554)
VERDICT X44-0211-02: duplicate tracker C-04 (audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:191; advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md item 4)
VERDICT X44-0212-01: needs-lab
VERDICT X44-0212-02: needs-lab
VERDICT X44-0212-03: code-note
VERDICT X44-0212-04: refuted
VERDICT X44-0212-05: confirmed-source
VERDICT X44-0212-06: duplicate tracker advisories/02-outside-threat-model-worth-fixing/60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md (cap patch QubesOS/qubes-vmm-xen#230 declined by the maintainer)
VERDICT X44-0213-01: needs-lab
VERDICT X44-0213-02: code-note
VERDICT X44-0214-01: code-note
VERDICT X44-0214-02: code-note

# XV-022: second review of the leads from XF44-0206 to XF44-0214 and XF44-0314

Reviewer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`). The finder lanes ran on Gemini 4 Neon (`gemini/gemini-4-neon` in every assistant turn of their transcripts). Source: r44 tree `/srv/lanes/xenwave/trees/r44` unless a line says r43. "dev-qubes" means `/srv/qubes-lab/repos/xen` at `119f9b8f47` (4.23-dev-636). For every file named below I diffed r44 against `git show HEAD:<file>` there. Lanes XF44-0206, XF44-0209, XF44-0210 and XF44-0314 reported no leads.

Reach is judged under Qubes defaults. AppVMs are PVH, HVM qubes get a Linux stub domain, XSM is off (dummy policy), the release hypervisor is built with `# CONFIG_DEBUG is not set` (`xen/.config:140`), and the dom0 tools are built without `NDEBUG`.

## X44-0207-01 | xen/include/xen/rwlock.h:415 | refuted

**Code.** The per-CPU read unlock clears this CPU's owner pointer with a plain store through `this_cpu_ptr()` (rwlock.h:415), then runs `smp_wmb()` and `preempt_enable()` (416-417). Nothing before the store is a barrier: in a release build `ASSERT()` is empty (bug.h:145) and so is `lock_exit()` (spinlock.h:36). A writer in `_percpu_write_lock()` waits until no CPU's pointer names the lock, and then enters.

**Reach.** Every guest reaches it through grant-table reads (`grant_read_unlock()`, grant_table.c:415-418) and p2m read locks (`mm_read_unlock()`, mm-locks.h:164-167).

**Why there is no defect in the Qubes build.**
- The compiler cannot move earlier accesses past the store. The store goes through a pointer produced by the asm in `RELOC_HIDE()` (compiler.h:162, percpu.h:56), so GCC must assume it may point at any escaped memory. Xen also builds with `-fno-strict-aliasing` (Config.mk:177), so no type-based exception applies, and loads or stores of grant-table or p2m data before the store stay before it.
- On x86 the CPU does not move a store ahead of earlier loads or stores.
- On a weakly ordered CPU (Arm), critical-section loads could complete after the NULL store is visible. That is the XSA-314 class: XSA-314 (`6890a04072e6`) added barriers to `_read_unlock()` and `_write_unlock()` only. Arm is not built for Qubes, so this is an upstream note only.

**Newer code and earlier reports.** dev-qubes is identical, and r43's rwlock.h is byte-identical to r44's. There is no tracker record.

## X44-0207-02 | xen/include/xen/rwlock.h:431 | refuted

**Code.** `_percpu_write_unlock()` clears `writer_activating` (rwlock.h:431) before `write_unlock()` (435). Fast-path readers look only at that flag, after their `smp_mb()` (rwlock.h:370-373). On x86 the release barrier inside `write_unlock()` is a compiler barrier (asm/spinlock.h:17, used at rwlock.h:247), and it comes after the flag store. In a release build nothing between the end of the critical section and the flag store orders memory. So in C, a plain store to another field of the same object, which GCC can prove does not alias the flag, may legally be emitted after the flag store.

**Why no reachable store depends on it.**
- p2m: `mm_write_unlock()` writes the per-CPU lock level through `this_cpu()` just before the unlock (mm-locks.h:145-153). That store may alias anything, so every earlier store stays before the flag store.
- Grant-table write sections end in opaque calls or in stores through loaded pointers, both of which keep order. These are the radix-tree calls (grant_table.c:1303-1307, 1586-1590), the copy-to-guest loop (2143-2155), `mfn_list[i]` (4305-4306), `put_page()` (4359) and `active_entry_release()` (3557-3560).
- The only plain store to a `struct grant_table` field just before the unlock is `gt->gt_version = op.version` (grant_table.c:3367), and it never runs under Qubes. Qubes patch 1015 sets `GNTTAB_MAX_VERSION 1` (grant_table.c:185-189), the table starts at version 1 (2027), version 2 is refused at 3238, and an unchanged version returns at 3244.
- x86 hardware keeps stores in order.

**Upstream note (not Qubes).** On Arm the flag store needs a full barrier before it, which is the same XSA-314 gap. An x86 build with grant v2 enabled (upstream's default, without patch 1015) could in principle emit the `gt_version` store after the flag store. Only the object code of such a build can show whether GCC does that.

**Newer code and earlier reports.** dev-qubes and r43 are identical; r43 also carries patch 1015 (grant_table.c:186). There is no tracker record.

## X44-0208-01 | xen/include/xen/sched.h:693 | code-note

**Code.** `domain_tot_pages()` returns `d->tot_pages - d->extra_pages` as an unsigned subtraction (sched.h:693-698). Both fields are protected by `d->page_alloc_lock` (sched.h:407). For a PGC_extra page, `assign_pages()` raises `extra_pages` (page_alloc.c:2609-2613) before `domain_adjust_tot_pages()` raises `tot_pages` (2648), all under that lock.

Two callers read the counters without the lock:
- `XENMEM_current_reservation` (memory.c:1674, XSM_TARGET at 1664).
- `getdomaininfo()` (domctl.c:96). `XEN_DOMCTL_getdomaininfo` reaches it at domctl.c:379-383, before the domctl lock is taken at 591.

If a reader runs inside that window, or reads `tot_pages` before the other CPU's update and `extra_pages` after it, it sees `extra_pages > tot_pages` once the domain has no ordinary pages left. The result then wraps to 0xffffffff. The free path lowers `extra_pages` first (page_alloc.c:2783-2790), so it cannot wrap.

**Reach.** The window needs a new PGC_extra page while the domain's ordinary page count is 0. After creation such pages come from ioreq-server pages, and only the device model can request them: `xsm_dm_op()` and `xsm_domain_resource_map()` require XSM_DM_PRIV (dummy.h:712-714, 779-782), which means the stub domain of that HVM qube. The stub domain can also free all of its target's ordinary pages with `XENMEM_decrease_reservation` (XSM_TARGET, dummy.h:243-246). So only an HVM qube's own stub domain can set this up, and only against its own target.

**Effect.** The ASSERT at sched.h:695 is compiled out in the release build, so there is no crash. One read returns 0xffffffff, either to the stub domain or target itself, or to a dom0 tool reading getdomaininfo for that qube (one wrong `tot_pages` sample). The other readers don't change this picture:
- `p2m_pod_set_mem_target()` (p2m-pod.c:315, 327) is dom0-only (`xsm_set_pod_target()` is XSM_PRIV, dummy.h:370-373), and with that value it takes its "no change" exits.
- `msi.c:964` and `p2m.c:508` read the count only while dom0 sets up a domain.
- `dump_pageframe_info()` (domain.c:212) and `numa.c:755` are debug-key output.

**Verdict.** This is a real unsynchronised read, but only the attacker's own stub domain can arrange it, and the result is a wrong number about its own target, so code-note.

**Newer code and earlier reports.** Unchanged in dev-qubes (page_alloc.c:2633/2670, sched.h:710-715). r43 has the same code (page_alloc.c:2380/2417, sched.h:659-664, memory.c:1520, domctl.c:109). No XSA covers it. A related but different report is LEAD X44-0122-03 (lane XF44-0122), a double read inside `p2m_pod_set_mem_target()`.

## X44-0211-01 | tools/console/client/main.c:254 | duplicate

**Code.** With `replace_escape` on (the default, main.c:358; xl exports `XEN_CONSOLE_REPLACE_ESCAPE`, xl_console.c:30/57), xenconsole replaces only 0x1B bytes in guest console output (main.c:254-259) before writing to the terminal (261). UTF-8 encoded C1 controls such as `c2 9b` (CSI) and `c2 9d` (OSC), and C0 controls other than ESC, pass through unchanged.

**Reach.** Any qube can write such bytes to its console. They reach a dom0 terminal only when an administrator runs `xl console` or xenconsole in dom0. Qubes' own console path, `admin.vm.Console`, runs `socat - OPEN:<pty>` into a disposable and does not use xenconsole (qubes-core-admin `qubes-rpc/admin.vm.Console`).

**Earlier record.** Tracker `work/EXP-U16/SUMMARY.md:16` lists the same gap under patch 1009, with a live check on perf2bm (R4.3.2, xen-runtime 4.19.6-7): "`c2 9b` passes in both modes". It points to C-04 and to the 08-LOW draft `aca3554`, which "additionally filters 8-bit control bytes 0x80-0x9f". dev-qubes and r43 are identical. The same filter in xenconsoled's log path is a separate location: V-022-01 in VARIANTS.md.

## X44-0211-02 | tools/console/client/main.c:402 | duplicate

**Code.** `case 'e':` (main.c:394-402) has no `break`, so `--escape` falls into `case 'r':` and sets `replace_escape = 0` (403-404). `xl_console.c:50-54` has the same fallthrough and then exports `XEN_CONSOLE_REPLACE_ESCAPE=0` (57). It needs a dom0 administrator to pass `-e`.

**Earlier record.** Tracker C-04 (`audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:35` and `:191-203`) and advisory 08-LOW item 4. EXP-U16 re-confirmed it live: `-e ^]` passes `1b 5b 33 31 6d` unchanged. dev-qubes and r43 are identical.

## X44-0212-01 | tools/console/daemon/io.c:1054 | needs-lab

**Code path.**
1. libxl makes console 0's directory dom0-owned, but writes `backend-id` as a frontend entry owned by the guest (libxl_console.c:325-326; libxl_device.c:188-191, 232-236, 245-248). Writing `backend-id` therefore fires xenconsoled's watch on the console directory (io.c:799), and `handle_xs()` runs `console_create_ring()` (io.c:1154-1159).
2. A guest can close its own end of the console event channel, and Xen then turns dom0's end into an unbound port (event_channel.c:817-820). On the next watch event, `console_create_ring()` sees an unchanged port number whose status is no longer interdomain (io.c:735-742). It sets both ports to -1 and closes and reopens the handle (744-755). The rebind then fails because the guest's port is free (event_channel.c:430-436).
3. On that failure `console_create_ring()` closes the handle and stores NULL (io.c:760-764). It keeps `master_fd`, the mapped ring and `is_dead == false`.
4. `maybe_add_console_tty_fd()` still polls `master_fd` for input whenever the guest ring has room (io.c:1286-1299; `ring_free_bytes()` reads the guest's indexes, 992-1006).
5. When input arrives, `handle_tty_read()` copies it into the ring and calls `xenevtchn_notify(con->xce_handle, con->local_port)` with NULL and -1 (io.c:1054). `xenevtchn_notify()` dereferences `xce->fd` with no check (tools/libs/evtchn/linux.c:69-71).

**Reach.** Any qube with kernel control (PVH, HVM, stub domain or driver domain) can arm this. The crash then needs input on that qube's console PTY from dom0. That can be an administrator's keystroke in `xl console`, or a `qvm-console-dispvm` session, where socat forwards the disposable terminal's input, including the terminal's own answers to queries in the guest output.

**Effect.** xenconsoled, a root daemon in dom0, dies with SIGSEGV. Its unit has `Type=simple` and no `Restart=` (tools/hotplug/Linux/systemd/xenconsoled.service.in, patch 1004). Console logging and console access then stop for every qube until someone restarts it, and qubes whose 2 KiB output ring fills wait in their console write path.

**Why a lab test.** The chain runs through libxl permissions, Xen event-channel states and xenconsoled. A test should show it end to end before anyone claims it.

**What a test should observe.** Inside a test qube, close the console event channel (the port in `console/port`) and rewrite `console/backend-id` with its current value. From dom0, write one byte to that qube's console PTY (the path in `console/tty`).
- With the bug, the journal shows xenconsoled exiting on signal 11, the unit stays failed, and other qubes' `/var/log/xen/console/guest-*.log` stop growing.
- Without it, xenconsoled keeps running.
- Also record whether a qube started afterwards stalls once its console ring is full.

**Newer code and earlier reports.** dev-qubes is identical to r44. r43 has the same code; it only lacks the `connection = XENCONSOLE_CONNECTED` lines after `out:` (io.c:784-787). No XSA touches io.c. The tracker has no match for `handle_tty_read`, `console_create_ring` or `xce_handle`. `work/ENTRY-XEN-20261217/INVENTORY.md:112` only notes that `backend-id` is guest-writable.

## X44-0212-02 | tools/console/daemon/io.c:1270 | needs-lab

**Code.** Rate limiting counts events per console (io.c:1118; 30 per 200 ms, 58-61). Only `console_evtchn_unmask()` advances `next_period` and resets `event_count` (1093-1098), and it returns early when `local_port == -1` (1084-1085; `console_enabled()`, 158-161).

`maybe_add_console_evtchn_fd()` tests `event_count >= 30` first and then uses `next_period` as the poll deadline (1270-1274). So if the rebind failure of X44-0212-01 happens while `event_count >= 30`, the deadline stays in the past for good. `handle_io()` turns a past deadline into a 1 ms timeout (1396-1403), and every timeout goes back to the top of the loop (1436-1437).

**Reach.** Any qube can do it with no dom0 action. It sends at least 30 console notifications inside one 200 ms period, then closes its port and rewrites `backend-id` before that period ends.

**Effect.** xenconsoled wakes every millisecond, with a full pass over all domains each time, for as long as that qube exists. There is no crash; the cost is dom0 CPU wake-ups and power.

**What a test should observe.** After the sequence, let the qube go idle. Over 10 s, `strace -c -p $(pidof xenconsoled)` or `perf stat -e syscalls:sys_enter_poll` should show about 1,000 `poll()` calls per second returning 0, against nearly none before. The rate should drop back when that qube shuts down.

**Newer code.** dev-qubes and r43 are the same.

## X44-0212-03 | tools/console/daemon/io.c:1436 | code-note

**Code.** `reset_fds()` clears the pollfd array but not the per-console indexes (io.c:1259-1264). Only `handle_console_ring()` and `handle_console_tty()` reset them to -1 (1138, 1317), and they run only after a `poll()` that returned more than 0. On EINTR (1416-1418) or a timeout (1436-1437) the loop starts again with the old indexes.

A console whose fd is not added again keeps an index that now points at another fd's slot. That happens in `maybe_add_console_tty_fd()` when the ring is full and the buffer empty (1286-1299), and in `maybe_add_console_evtchn_fd()` while rate-limited or when `buffer_available()` is false (1270-1281).

**Reach and effect under Qubes defaults.** An honest console can't go stale. Between a timeout and the next pass its free ring space can only grow, and its buffer and event count don't change, so it is added again. Only a qube that rewrites its own `in_cons`/`in_prod` can make its own index stale, and the misread `revents` then act on that qube's own console:
- `handle_tty_write()` with an empty buffer writes 0 bytes, which counts as a broken tty (1069-1074).
- A read of its non-blocking master (`O_NONBLOCK`, io.c:623) fails with EAGAIN (1044-1045).

Both recreate that qube's own PTY (1008-1016), which disconnects anyone attached to its console. The effect stays with the attacker's own console, so code-note.

**Non-default mode.** With `--overflow-data=keep`, a stale event-channel index could make xenconsoled call `xenevtchn_pending()` on an fd that has no pending event. The evtchn fd is blocking (no `O_NONBLOCK`, linux.c:39-45), so xenconsoled would block for all consoles. Qubes runs with the default discard mode (daemon/main.c:41, no `-o` in the unit file).

**Fix direction.** Set `master_pollfd_idx` and `xce_pollfd_idx` to -1 when the fd is not added, or at the top of every pass.

**Newer code.** dev-qubes and r43 are the same.

## X44-0212-04 | tools/console/daemon/io.c:799 | refuted

**Code.** xenconsoled watches the console directory (io.c:797-801) and runs `console_create_ring()` for each event (1154-1159). Each run costs two reads in `xs_gather()`, one read of `type` and one `EVTCHNOP_status` (685-742). It only rebinds when the port is no longer bound.

**Why there is no defect here.** The watch is how xenconsoled learns about ring and port changes, and the work per event is small and fixed. It is true that the guest owns `backend-id` and sets the event rate, because xenstored charges an unprivileged domain's writes only while some transaction is open (`wrl_apply_debit_direct()` returns at tools/xenstored/domain.c:379-381 when `wrl_ntransactions` is 0). That is a xenstored property, shared by every guest-writable node any dom0 daemon watches, not a fault in this code. In this lead the watch is only the trigger; the defects are the failure handling in X44-0212-01 and X44-0212-02. The same unlimited event rate is what makes X44-0213-01 possible (SUMMARY.md).

## X44-0212-05 | tools/console/daemon/io.c:351 | confirmed-source

**Code.** Whether the next guest-log write needs a timestamp is kept in a single static variable, `log_time_guest_needts` (io.c:73). Every console's `buffer_append()` (348-351) and `create_console_log()` (471-474) pass it to `write_with_timestamp()`, which sets it from the last chunk written (287). The hypervisor log has a variable of its own (72).

**Reach.** The Qubes unit file from patch 1004 sets `XENCONSOLED_ARGS="--replace-escape --timestamp=all"` with `--log=all`. That gives `log_time_guest = 1` (daemon/main.c:154-156) and `log_guest = 1` (138-140). Any qube writing to its console reaches the code.

**Effect.**
- If qube A's last chunk has no trailing newline, the next line logged for qube B gets no timestamp.
- If B is mid-line and A's chunk ends with a newline, or a log is opened ("Logfile Opened\n"), B's line continues after a timestamp inserted in the middle.
- Only the timestamp prefix changes; no bytes move between log files.

**Why no test is needed.** The variable is shared by construction (one static used for every console), the options that enable the path are fixed in the shipped unit file, and the effect follows directly from io.c:283-288. It has no security impact: it is log formatting only, worth a tracker note at most.

**Newer code and earlier reports.** dev-qubes and r43 are identical. The tracker has no match for `log_time_guest_needts`.

## X44-0212-06 | tools/console/daemon/io.c:348 | duplicate

This is tracker advisory 60, section 3 "Unbounded guest console logs in `xenconsoled`". Its cap patch, QubesOS/qubes-vmm-xen#230, was declined by the maintainer ("may cause loosing important logs"). EXP-U16 re-confirmed the growth live (3.44 MB/s with newline-only output). The reviewer's extra details, two `write()` calls per newline and an unthrottled error syslog on ENOSPC (io.c:358-361), are the same defect. dev-qubes and r43 are unchanged.

## X44-0213-01 | tools/libs/light/libxl_aoutils.c:75 | needs-lab

**Code.**
- `xswait_xswatch_callback()` reads the watched node on every event into the event context's gc (libxl_aoutils.c:64-80).
- `watchfd_callback()` drains every queued watch event in one `for (;;)` loop inside a single event context (libxl_event.c:681-757). It returns only when `xs_check_watch()` reports EAGAIN (690-692).
- Until then, every allocation stays in that gc, and `libxl__ptr_add()` scans the gc's pointer array from index 0 on each allocation (libxl_internal.c:45-73).
- Timeouts, including the 60 s pvcontrol timeout (libxl_domain.c:826), are only dispatched after the fd callback returns.

**Reach.** libxl waits with xswait on nodes that a qube owns:
- `control/shutdown` during shutdown and reboot. `libxl__domain_pvcontrol()` rewrites the node with the guest as owner (libxl_domain.c:775-777, 806-827), and `pvcontrol_cb()` keeps waiting as long as the value is non-empty (834-840, 876-889).
- Backend `state` nodes of driver-domain backends, through `libxl__ev_devstate_wait()` (libxl_event.c:1064-1089). `devstate_callback()` keeps waiting on any other state (1049-1057).

Qubes drives both through libvirt: the first on every `qvm-shutdown`, the second when devices are attached to sys-net or sys-usb backends.

**Why it may matter.** xenstored charges an unprivileged domain's writes only while a transaction is open (tools/xenstored/domain.c:369-393). Otherwise a qube can rewrite its own node as fast as xenstored serves its requests, and each write sends libxl one watch event. If events arrive faster than libxl can handle each one (a synchronous `xs_read` plus the growing gc scan), the drain loop never finds the queue empty. libvirtd's libxl event thread then keeps the ctx lock, the xswait timeout cannot fire, and every event keeps one node value (up to 2,048 bytes by default, xenstored domain.c:109) allocated. Whether a qube can stay ahead is a timing question: xenstored serves one request per connection per loop, and its thread and libxl's run at the same time. Only a test can answer it.

**Effect, if it holds.** libvirtd stalls for all domains for as long as the flood lasts, and its memory grows. Availability only.

**What a test should observe.** Start `qvm-shutdown <test-qube>` while root in that qube rewrites `control/shutdown` with a non-empty value in a tight loop, without transactions.
- With the bug, the shutdown call is still pending well past 60 s, and `virsh -c xen:/// list` or `qvm-start` of another qube blocks while the flood runs. libvirtd's RSS rises, and `perf top` shows it spending its time in `watchfd_callback` and `libxl__ptr_add`.
- Without it, the timeout fires at 60 s and other operations go on.

**Other lanes and newer code.** This is the same chain as LEAD X44-0229-01 (lane XF44-0229, libxl_event.c:689), reported in this wave from the event-loop side; one lab run settles both. libxl_aoutils.c, libxl_event.c and libxl_domain.c's pvcontrol code are identical in dev-qubes, and the first two are identical in r43. There is no earlier report.

## X44-0213-02 | tools/libs/light/libxl_aoutils.c:597 | code-note

**Code.** `libxl__async_exec_start()` registers the timeout (libxl_aoutils.c:586-591). If `libxl__ev_child_fork()` then fails, it returns ERROR_FAIL (596-599, 610-611) with the timeout still registered.

In `device_hotplug()` that failure goes to `device_hotplug_done()` and then `device_hotplug_clean()` (libxl_device.c:1350-1362, 1436-1461). Its `assert(!libxl__async_exec_inuse(...))` evaluates `assert(time_inuse == child_inuse)` (libxl_aoutils.c:616-618) with true against false, and aborts. The tools build has no `NDEBUG`, so the assert is active.

**Reach.** It needs `fork()` to fail in dom0 (process limit or memory) while a hotplug script runs for a dom0-backed device. Guests don't control that.

**Effect.** libvirtd or xl aborts. The other callers (COLO, Remus, netbuffer, DRBD) aren't used by Qubes.

**Verdict and fix.** Only dom0 conditions trigger it, so code-note. The fix is to deregister `aes->time` on the fork-failure path.

**Newer code.** dev-qubes and r43 are identical.

## X44-0214-01 | tools/libs/light/libxl_console.c:335 | code-note

**Code.**
- `libxl__device_console_add()` always appends `output` to the read-only frontend entries, with `console->output` as its value (libxl_console.c:335-336).
- `libxl__xs_writev_perms()` skips entries whose value is NULL (libxl_xshelp.c:60-73), so a NULL `output` leaves no node at all.
- For consoles other than console 0, the frontend directory is owned by the frontend domain (libxl_device.c:232-241), which can then create `output` itself.
- `spawn_stub_launch_dm()` leaves console 2 (STUBDOM_CONSOLE_RESTORE) with no output on a normal start (libxl_dm.c:2342-2346). A dom0 QEMU serving that console would read the node as its chardev spec.

The `tty` entry just below already falls back to "" (libxl_console.c:337-341); `output` has no such fallback.

**Reach under Qubes.** None in Qubes' configuration:
- The Qubes hack creates only console 0 when the HVM qube has no serial port (libxl_dm.c:2304-2313), and Qubes' libvirt template has none.
- Console 0 always has `output` (2332).
- `need_qemu` no longer forces a dom0 QEMU for stub domains (2367, 2504-2522; upstream had `1 ||`).
- Even with a serial port set up by dom0, no dom0 QEMU serves consoles 1 to 3 unless the stub domain also needs one for vfb, vkb or 9pfs, and Qubes dom0 doesn't install qemu-system-x86.

**Verdict.** The gap in libxl is real, but only dom0 configuration that Qubes doesn't use exposes it, so code-note.

**Upstream follow-up.** With upstream's unconditional dom0 QEMU for stub-domain consoles, whether QEMU ever reads a stub-domain-created `output` depends on when QEMU retries console 2. That is a QEMU-side question, not checked here.

**Newer code.** dev-qubes is identical apart from an unrelated XenGT removal in libxl_dm.c. r43 is identical at these lines (libxl_console.c:325/335, libxl_device.c:232).

## X44-0214-02 | tools/libs/light/libxl_console.c:512 | code-note

**Code.** `libxl__device_channel_from_xenstore()` reads `connection` with `libxl__xs_read_checked()`, which returns success with NULL when the node is missing (libxl_xshelp.c:213-223). The result goes straight to `strcmp()` (libxl_console.c:509-512).

**Reach.**
- The node lives in dom0's `/libxl/<domid>/device/console/<n>` tree, so a guest can't remove it.
- It can only be missing during a race with domain destruction (the reads are outside a transaction, 545-566) or in a broken entry.
- The function runs only for channels, that is consoles with a name (554-557). Qubes configures no Xen channels, and libvirt asks for the list only when a domain has some.

**Effect.** The dom0 process listing the channels crashes. code-note.

**Newer code.** dev-qubes and r43 are the same. The same pattern in `libxl_usb.c` is V-022-02 in VARIANTS.md.
