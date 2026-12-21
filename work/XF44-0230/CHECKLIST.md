# Bug-Class Checklist — X44-0230 (`tools/libs/light/libxl_event.c:1485-2468`)

Reviewed all 45 functions in `tools/libs/light/libxl_event.c:1485-2468` (r44).

- **a. Sizes, counts, and indices from a guest:**
  Checked bit shifts `1UL << event->type` (`libxl__event_occurred:1645`) and `(uint64_t)1 << ev->type` (`event_check_internal:1694`) against `libxl_event_type` (1..5 in `libxl_types.idl:1314-1320`); checked `unsigned long typemask` parameter narrowing in `event_check_internal:1686` (64-bit on x86_64); checked `nfds > INT_MAX / sizeof(struct pollfd) / 2` before `libxl__realloc` (`eventloop_iteration:1883-1884`); checked `manip_refcnt < INT_MAX` (`ao__manip_enter:2013`), `nested_progeny < INT_MAX` (`libxl__nested_ao_create:2441`), `progress_reports_outstanding++` (`libxl__ao_progress_report:2408`, single call site per domain create), and fixed 256-byte read buffer (`libxl__self_pipe_eatall:1776`). Leads: none.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  Checked all array accesses in lines 1485-2468 (`fds[0]`/`fds[1]` in `libxl__pipe_close:1729-1731` and `libxl__pipe_nonblock:1745-1749`, `p->wakeup_pipe[0..1]` in `libxl__poller_init:1803-1804` and `libxl__poller_wakeup:1853`, `poller->fd_polls` in `eventloop_iteration:1877-1908`). Userspace dom0 library with no guest-controlled array indices in this chunk. Leads: none.

- **c. Guest memory double-fetch / guest handle copies:**
  Checked all 45 functions for guest-memory reads or hypercall handle copies; none exist in userspace `libxl_event.c:1485-2468`. Leads: none.

- **d. Locking, RCU, teardown races, and use-after-free:**
  Checked `CTX_LOCK`/`CTX_UNLOCK` pairing, `osevent_in_hook` guards, nexus lifecycle, callback queue draining order, poller wakeups, AO `manip_refcnt` across unlocks, and `root->abortables` list maintenance across `libxl_osevent_occurred_fd:1505-1520`, `libxl_osevent_occurred_timeout:1522-1542`, `egc_run_callbacks:1567-1619`, `libxl__event_occurred:1640-1658`, `eventloop_iteration:1861-1913`, `libxl_event_wait:1915-1952`, `ao__manip_enter/leave:2011-2022`, `ao__check_destroy:2024-2030`, `libxl__ao_inprogress:2162-2238`, `ao__abort:2243-2296`, `libxl__ao_abortable_register/deregister:2347-2378`, and `libxl__nested_ao_create/free:2430-2459`. Leads: `X44-0230-01`, `X44-0230-02`, `X44-0230-03`.

- **e. Reference counts, leaks, and underflows on error paths:**
  Checked `ao->manip_refcnt` (`ao__manip_enter:2011`, `ao__manip_leave:2017`, `libxl__ao_create:2137`, `libxl__ao_inprogress:2235`, `ao__abort:2250,2291`), `ao->progress_reports_outstanding` (`libxl__ao_progress_report:2408`, `egc_run_callbacks:1603`, `libxl__ao_complete_check_progress_reports:2099`), `root->nested_progeny` (`libxl__nested_ao_create:2442`, `libxl__nested_ao_free:2456`), and poller get/put pairing (`libxl__poller_get/put:1820-1847`, `libxl_event_wait:1925,1948`, `libxl__ao__destroy:2037`, `libxl__ao_inprogress:2227`). Also checked event leak on dropped `egc->occurred_for_callback` entry. Leads: `X44-0230-02`.

- **f. Error paths leaving state half-updated:**
  Checked error exits in `libxl__pipe_nonblock:1734-1756`, `libxl__poller_init:1793-1811`, `libxl__poller_get:1820-1840`, `eventloop_iteration:1861-1913`, `libxl_event_wait:1915-1952`, `libxl__ao_create_fail:2043-2054`, `libxl__ao_create:2125-2159`, `libxl__ao_inprogress:2162-2238`, and `ao__abort:2243-2296`. Checked timeout expiry state update in `libxl_osevent_occurred_timeout:1522-1542` (unlinks `CTX->etimes` and clears `ev->func` in `time_occurs` without unlinking `ev->abrt`). Leads: `X44-0230-01`.

- **g. Hypercall continuations and preemption:**
  Checked all loops in chunk (`egc_run_callbacks:1579`, `event_check_internal:1693`, `libxl__self_pipe_wakeup:1763`, `libxl__self_pipe_eatall:1777`, `eventloop_iteration:1874`, `libxl_event_wait:1928`, `libxl__ao_inprogress:2192`, `ao__abort:2268`, `libxl_ao_abort:2304`). Not hypervisor hypercall code; checked `ao__abort:2268` infinite-loop risk if `root->abortables` contains a cycle from duplicate insertion. Leads: `X44-0230-01`.

- **h. `ASSERT()`-only checks and reachable crash/`exit`/`abort` paths:**
  Checked all `assert()`, `abort()`, and `exit(-1)` sites across lines 1485-2468: `libxl_osevent_register_hooks:1496-1497`, `libxl_osevent_occurred_fd:1510`, `libxl_osevent_occurred_timeout:1526,1534`, `libxl__event_disaster:1564`, `egc_run_callbacks:1602`, `libxl__self_pipe_wakeup:1766,1769`, `libxl__self_pipe_eatall:1781,1784`, `ao__manip_enter/leave:2013,2019`, `ao__check_destroy:2027`, `libxl__ao_create_fail:2047-2051`, `libxl__ao_inprogress_gc:2058-2060`, `libxl__ao_complete:2068-2071`, `libxl__ao_complete_check_progress_reports:2099,2105`, `libxl__ao_inprogress:2169-2171,2193`, `ao__abort:2269,2272`, `libxl__ao_progress_report:2401`, `ao_nested_root:2426`, `libxl__nested_ao_create:2435,2441`, `libxl__nested_ao_free:2452,2454-2455`. Checked reachability of `ao__abort:2269` (`assert(!parent->complete)`) when stale `ev->abrt` remains linked. Leads: `X44-0230-01`.

- **i. Uninitialized data copied to a guest:**
  Checked all allocations and outputs (`libxl__event_new:1674`, `libxl__poller_get:1829`, `libxl__ao_create:2131`, `libxl__ao_progress_report:2407`, `libxl__nested_ao_create:2438`); all zero-initialized and stay in dom0 memory (nothing copied to a guest). Leads: none.

- **j. 32-bit compat translation; PV/HVM/PVH differences; other vCPU state:**
  Checked userspace ABI types (`unsigned long typemask` at `event_check_internal:1686` vs `uint64_t` in callers; harmless on x86_64 and `libxl_event_type` <= 5). No PV/HVM/PVH hypervisor branch or vCPU state handling in this chunk. Leads: none.

- **k. XSM checks for stub domains or driver domains:**
  Userspace `libxl` library running in dom0 (or driver domain `xl devd`); no hypervisor `xsm_*` checks apply. Leads: none.

- **l. Chunk XSA history:**
  `xsa-history.tsv` lists no XSAs touching `tools/libs/light/libxl_event.c`. Checked `git log` of the file in newest upstream `xen` (`7fbebfa540`, `9096f0e01e`, `31c836f4da`, `f3e4fb552a`, `5a533d0ba5`): commit `31c836f4da` added abortable support to `time_deregister` (`afterpoll_internal` path) while omitting it in `libxl_osevent_occurred_timeout`. Leads: `X44-0230-01`.
