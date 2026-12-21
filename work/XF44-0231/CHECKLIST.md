# Bug-Class Audit Checklist: X44-0231

Chunk: `X44-0231` | Tree: `r44` | Files: `tools/libs/light/libxl_exec.c:1-398` (13 functions), `tools/libs/light/libxl_internal.c:1-807` (37 functions).

Note on `scope.tsv` reachability:
- `tools/libs/light/libxl_exec.c`: `scope.tsv` classifies it as `G` ("libxl reads xenstore nodes a guest, stub domain, or driver-domain backend can write, or QMP replies"). Inspection of all 13 functions and their callers shows `libxl_exec.c` does not read guest-, stubdom-, or driver-domain-writable xenstore paths or QMP replies under Qubes defaults: all `ss->xspath` and `ss->pidpath` values passed to `libxl__spawn_spawn` and `libxl__spawn_record_pid` (`libxl_dm.c:2412-2414,2750-2752,2995-2998,3420-3427`, `libxl_9pfs.c:134-136`) live under dom0-owned `/local/domain/0/`, dom0-owned `roperm` `/local/domain/<id>/image/`, dom0-only `noperm` `/libxl/<id>/`, or `/dev/null`; `libxl__spawn_initiate_detach`/`failure` are called from QMP callbacks only for local dom0 QEMU, not Linux stubdomains. The only indirect stubdom influence under Qubes defaults is waitpid `status` if dom0's `stubdom-qmp-proxy` exits during startup.
- `tools/libs/light/libxl_internal.c`: Truly `G`, but via the mini-GC allocator/tracker (`libxl__ptr_add` and `libxl__malloc`/`zalloc`/`calloc`/`realloc`/`strdup`/`strndup`) and logging (`libxl__logv`/`libxl__log`) called while parsing stubdom QMP JSON replies (`libxl_qmp.c:1678`, `libxl_json.c:729`) and xenstore reads, rather than via `libxl__device_model_version_running` (which reads dom0-private `noperm` `/libxl/<domid>/dm-version`) or `libxl__parse_mac` (which reads dom0-private `/libxl/` or dom0 JSON).

## a. Sizes, counts, and indices from a guest
- Checked `libxl_exec.c:22-67` (`check_open_fds`): fixed fd loop `4..255`, `readlink(path, linkpath, PATH_MAX)` into `char linkpath[PATH_MAX+1]`, NUL-terminated at `linkpath[len]` when `len > 0`; `snprintf` bounded to `PATH_MAX`. No guest-controlled sizes/counts.
- Checked `libxl_exec.c:69-107` (`libxl__exec`): `env` loop checks `env[i] != NULL && env[i+1] != NULL` before indexing `env[i+1]`, preventing OOB read on odd-length arrays.
- Checked `libxl_exec.c:356-372` (`spawn_middle_death`): compares raw waitpid `status` against `<= 127` and `< 255` instead of `WEXITSTATUS(status)` (clear dom0 diagnostic bug; non-zero exit codes have `status >= 256` and skip error logging, while `ss->rc = ERROR_FAIL` is still set).
- Checked `libxl_internal.c:45-74` (`libxl__ptr_add`): `int new_maxsize = gc->alloc_maxsize * 2 + 25` is bounded before signed overflow by `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` (`libxl_internal.c:63`), hitting the assertion at ~209M slots (~1.67 GiB pointer array) before `int` overflow; however, linear scan `for (i = 0; i < gc->alloc_maxsize; i++)` (`libxl_internal.c:56-61`) has no upper bound on allocations per `gc` and causes quadratic O(N^2) work when a stubdom drives allocation counts via QMP JSON parsing. **Lead: X44-0231-01**.
- Checked `libxl_internal.c:93-141` (`libxl__malloc`, `libxl__zalloc`, `libxl__calloc`, `libxl__realloc`): `libxl__calloc` relies on glibc `calloc(nmemb, size)` overflow checking; `libxl__realloc` checks `new_ptr == NULL && new_size != 0` and clears the gc slot when `new_size == 0` returns `NULL`.
- Checked `libxl_internal.c:143-161` (`libxl__vsprintf`): two-pass `vsnprintf` checks `assert(ret >= 0)` and allocates `ret + 1`; signed `ret + 1` overflow would require a >=2 GiB formatted output, not reachable from xenstore or 1 MiB async QMP messages.
- Checked `libxl_internal.c:266-315` (`libxl__file_reference_map`/`unmap`): `st_buf.st_size` passed directly to `mmap` (x86_64 `off_t` and `size_t` are both 64-bit; zero-length fails `mmap` with `EINVAL`); unused under Qubes (`--disable-pygrub`).
- Checked `libxl_internal.c:317-346` (`libxl__parse_mac`, `libxl__compare_macs`): fixed 6-byte loops; `libxl__parse_mac` does not reject trailing bytes after a 6th colon or `+`/`-`/whitespace prefixes accepted by `strtol` (dom0-only inputs from `/libxl/` or dom0 config).
- Checked `libxl_internal.c:570-598` (`libxl__update_domain_configuration`): indexes `dst` and `src` up to `src`'s device count; sole caller `domcreate_complete` (`libxl_create.c:2119`) passes `d_config_saved` copied from `d_config` with identical counts.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Not applicable to userspace dom0 toolstack code in `tools/libs/light/` (Xen's `array_index_nospec()`/`evaluate_nospec()` are hypervisor Spectre v1 barriers in `xen/`). Checked all array indexing in both files (`check_open_fds:57`, `libxl__exec:94-97`, `libxl__ptr_add:57-71`, `libxl__free_all:84-85`, `libxl__realloc:133-134`, `libxl__parse_mac:324`, `libxl__compare_macs:341-342`, `libxl__mac_is_default:350-351`, `libxl__update_domain_configuration:578-588`): none uses a guest-supplied integer as an array index.
- Leads: none.

## c. Guest memory read twice (double fetch) / unchecked guest handles
- Not applicable (userspace `libxl` does not use hypervisor `copy_from_guest`/`copy_to_guest` or guest handles).
- Checked external-input reads (xenstore, filesystem, QMP buffers passed via callers):
  - `libxl__device_model_version_running` (`libxl_internal.c:389`) reads `/libxl/<domid>/dm-version` once (dom0-only `noperm`).
  - `libxl__lock_file` (`libxl_internal.c:438-451`) and `ev_lock_child_callback` (`libxl_internal.c:730-746`) compare `fstat(fd)` against `stat(lockfile)` to defend against TOCTOU unlink races on dom0 lockfiles.
  - `libxl__get_domain_configuration` (`libxl_internal.c:522`) reads dom0-only `libxl-json` userdata once into a private heap buffer.
- Leads: none.

## d. Locking, races, RCU, teardown, and use-after-free
- Checked `libxl_exec.c:196-390` (`libxl__spawn_*` state machine): runs under `CTX_LOCK`; `spawn_detach` kills `ss->mid.pid` only while `ss->mid` is in-use (unreaped, preventing PID reuse); `spawn_middle_death` calls `spawn_cleanup` before invoking `failure_cb` or `detached_cb` as its last action.
- Checked `libxl_internal.c:45-91,120-141` (`libxl__ptr_add`, `libxl__free_all`, `libxl__realloc`): `libxl__free_all` sets `gc->alloc_ptrs[i] = NULL` before `free(ptr)` and resets `alloc_ptrs`/`alloc_maxsize`, preventing double-free. However, when `qmp_ev_callback_readable` (`libxl_qmp.c:1569`) runs inside `libxl_osevent_occurred_fd` (`libxl_event.c:1509`) with `CTX_LOCK` held, `libxl__ptr_add`'s O(N^2) linear scan starves the global `CTX_LOCK` across the entire `libxl`/`virtxend` process. **Lead: X44-0231-01**.
- Checked `libxl_internal.c:354-379` (`libxl__init_recursive_mutex`): creates recursive `CTX->lock` once during `libxl_ctx_alloc`; no guest reach (minor dom0-only error-path bug destroys uninitialized `attr` if `pthread_mutexattr_init` fails).
- Checked `libxl_internal.c:402-514` (`libxl__lock_file`, `libxl__unlock_file`, `libxl__lock_domain_userdata`, `libxl__lock_domid_history`): `libxl__unlock_file` unlinks before closing `carefd` to avoid the lockfile race, but `libxl__lock_file:459` calls `libxl__unlock_file(lock)` on `open`/`flock`/`fstat`/`stat` failure without holding the lock (dom0-only race/unlinking bug), and `libxl__lock_domain_userdata:493-499` omits a NULL check on `lock` before calling `libxl__unlock_file(lock)` if `libxl_domain_info` fails (dom0-only NULL deref).
- Checked `libxl_internal.c:600-799` (`ev_slowlock_*`): properly guards `unlink(lock->path)` with `lock->held` (`libxl_internal.c:779`), opens without `O_CLOEXEC` (mitigated by `libxl_fd_set_cloexec` and `flock(LOCK_UN)` on unlock), and `libxl__ev_slowlock_dispose` kills/deregisters `lock->child` before `libxl__ev_slowlock_unlock` asserts `!libxl__ev_child_inuse`. Noted dom0-only infinite loop in `ev_lock_prepare_fork:685-698` where `break` only exits `switch (errno)` on non-`EINTR` `flock` errors.
- Leads: `X44-0231-01`.

## e. Reference counts, file descriptors, and allocation leaks on error paths
- Checked `libxl_exec.c:69-107` (`libxl__exec`): deduplicated closing of `stdinfd`/`stdoutfd`/`stderrfd` when `> 2`; child exits via `_exit(-1)` on `setenv`/`execvp` error.
- Checked `libxl_exec.c:202-269` (`libxl__spawn_spawn`): `out_err` calls `spawn_cleanup` stopping xswait; middle process kills inner child and `_exit(127)` if `midproc_cb` fails; minor dom0-only bug calls `exit(255)` instead of `_exit(255)` at line 240 on inner `fork()` failure.
- Checked `libxl_internal.c:45-91` (`libxl__ptr_add`, `libxl__free_all`): `libxl__ptr_add` overwrites `gc->alloc_ptrs` with `realloc()` return value and immediately aborts via `libxl__alloc_failed` if NULL (no leak on abort); all `ev->ao->gc` allocations made during ignored QMP events remain pinned in `ev->ao->gc` until AO completion (**Lead: X44-0231-01**).
- Checked `libxl_internal.c:215-247` (`libxl__logv`): frees `base` whenever `base != enomem` and restores `errno`.
- Checked `libxl_internal.c:266-315` (`libxl__file_reference_map`/`unmap`): always closes `fd` at `out:` on both error and success paths; unmap resets `mapped`/`data`/`size` on success.
- Checked `libxl_internal.c:402-568` (`libxl__lock_*`, `libxl__get/set_domain_configuration`): `data`/`d_config_json` freed on all paths; `libxl__lock_file` closes `carefd` on retry and error paths.
- Checked `libxl_internal.c:624-799` (`ev_slowlock_*`): closes `lock->fd` and frees `lock->path` in `libxl__ev_slowlock_unlock` on all error, retry, unlock, and dispose paths.
- Leads: `X44-0231-01`.

## f. Error paths that leave state half-updated
- Checked `libxl_exec.c:202-269,309-390`: `libxl__spawn_spawn` calls `spawn_cleanup` on `out_err`; `spawn_fail` keeps first non-zero `ss->rc` and transitions cleanly through `spawn_middle_death`.
- Checked `libxl_internal.c:215-247` (`libxl__logv`): error path on `vasprintf` failure (`rc < 0` at `libxl_internal.c:231`) jumps via `goto x;` past `fileline[0] = 0;` (`:233`) and `domain[0] = 0;` (`:237`), leaving both stack buffers uninitialized when passed to `xtl_log` (`:241-244`). **Lead: X44-0231-02**.
- Checked `libxl_internal.c:354-379` (`libxl__init_recursive_mutex`): error path at `:360-363` jumps to `out:` and calls `pthread_mutexattr_destroy(&attr)` on uninitialized `attr` (dom0-only init path).
- Checked `libxl_internal.c:402-461` (`libxl__lock_file`): error path at `:459` calls `libxl__unlock_file(lock)` before lock acquisition, unlinking `lock->path` (dom0-only).
- Checked `libxl_internal.c:485-504` (`libxl__lock_domain_userdata`): missing NULL check on `lock` from `libxl__lock_file` before error cleanup `libxl__unlock_file(lock)` at `:499` (dom0-only).
- Checked `libxl_internal.c:640-768` (`ev_lock_prepare_fork`, `ev_lock_child_callback`): parent error paths invoke `libxl__ev_slowlock_unlock` (which checks `lock->held` before `unlink` and resets all fields via `ev_slowlock_init_internal`); child `flock` error path loops infinitely due to `break` inside `switch` at `:696` (dom0-only).
- Leads: `X44-0231-02`.

## g. Hypercall continuations, preemption, and unbounded work
- Hypercall continuations are not applicable to userspace `libxl`, but checked all loops and blocking/event-loop paths for unbounded non-preemptible work under `CTX_LOCK`:
  - `libxl_internal.c:56-61` (`libxl__ptr_add`): linear scan from index 0 on every allocation inside `libxl_osevent_occurred_fd` (`CTX_LOCK` held) causes quadratic O(N^2) CPU work when parsing stubdom QMP JSON arrays or repeated ignored QMP events (`libxl_qmp.c:1590-1692`). **Lead: X44-0231-01**.
  - `libxl_internal.c:131-137` (`libxl__realloc`): linear scan of `gc->alloc_ptrs` on pointer relocation compounds the same O(N^2) behavior when `flexarray_grow` reallocates JSON arrays/maps in `libxl_json.c`.
  - `libxl_exec.c:34` (`check_open_fds`): bounded `4..255`.
  - `libxl_exec.c:251-259` (`libxl__spawn_spawn`): `waitpid` loop in middle child only retries on `EINTR`.
  - `libxl_internal.c:411-454` (`libxl__lock_file`) and `685-698` (`ev_lock_prepare_fork`): dom0-only flock loops; noted infinite loop in `ev_lock_prepare_fork:696` on non-`EINTR` `flock` error.
- Leads: `X44-0231-01`.

## h. `ASSERT()` / `assert()`, `BUG()`, `BUG_ON()`, `abort()`, `panic()` paths reachable by a guest
- Verified in `meta/r44/` and `xen.spec.in` that `libxl` is compiled without `-DNDEBUG` (so standard C `assert()` is active in shipped Qubes packages).
- Checked every `assert()` and `abort()` in both files:
  - `libxl_exec.c:66` (`check_open_fds`): `abort()` only when dom0 env `_LIBXL_DEBUG_EXEC_FDS >= 2`.
  - `libxl_exec.c:254,257` (`libxl__spawn_spawn`): `waitpid` invariants on middle process's own direct child.
  - `libxl_exec.c:273,284,285,314,388` (`spawn_cleanup`, `spawn_detach`, `spawn_fail`, `spawn_middle_death`): all state-machine invariants verified across all callers.
  - `libxl_internal.c:39` (`libxl__alloc_failed`): `abort()` on memory allocation failure; reachable if a compromised stubdom exhausts dom0 memory via repeated ignored QMP events into `ev->ao->gc` (or legacy uncapped `qmp_next`). **Lead: X44-0231-01**.
  - `libxl_internal.c:63` (`libxl__ptr_add`): `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` aborts dom0 `libxl`/`virtxend` if a single `gc` exceeds 104,857,575 pointers (e.g. via repeated ignored QMP events accumulating in `ev->ao->gc`). **Lead: X44-0231-01**.
  - `libxl_internal.c:81` (`libxl__free_all`), `132` (`libxl__realloc`), `153` (`libxl__vsprintf`), `774` (`libxl__ev_slowlock_unlock`): internal caller invariants; `libxl__vsprintf:153` `assert(ret >= 0)` would only trigger on >=2 GiB formatted string or encoding error (`%ls` not used).
- Leads: `X44-0231-01`.

## i. Data copied to a guest that was not fully initialized
- Checked all outputs of both files: neither `libxl_exec.c` nor `libxl_internal.c` copies structures to guest memory or writes untrusted-readable xenstore blobs with struct padding (`libxl__spawn_record_pid` writes only `"%d"` PID text to dom0-owned `pidpath`).
- Checked internal stack/heap initialization: `libxl__logv` (`libxl_internal.c:225-244`) leaves stack buffers `fileline[256]` and `domain[256]` uninitialized on the `vasprintf` failure path (`goto x`), passing uninitialized stack bytes to `xtl_log` (dom0 logs only, not copied to a guest). **Lead: X44-0231-02**.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Userspace dom0 toolstack on Qubes OS is x86_64 only (`libxenlight.so`); no 32-bit hypercall compat layer or vCPU state transitions exist here.
- Checked domain-type differences under Qubes OS defaults:
  - PVH AppVMs: no device model and no stubdomain, so neither `spawn_qmp_proxy` nor QMP JSON parsing (`qmp_ev_callback_readable` -> `libxl__ptr_add`) runs for PVH qubes.
  - HVM qubes (`sys-net`, `sys-usb`, Windows/HVM qubes): run with a PV64 Linux stubdomain and dom0 `vchan-socket-proxy`, which exposes `qmp_ev_callback_readable` -> `libxl__json_parse` -> `libxl__ptr_add` (**Lead: X44-0231-01**) and QMP error logging -> `libxl__logv` (**Lead: X44-0231-02**).
- Leads: `X44-0231-01`, `X44-0231-02`.

## k. XSM / permission boundaries (stub domain / driver domain privilege checks)
- Userspace `libxl` runs in dom0; checked xenstore permissions on all paths touched by or passed into this chunk:
  - `libxl__spawn_record_pid` (`libxl_exec.c:147`): all `pidpath` targets (`/local/domain/<id>/image/*`, `libxl/<id>/*`, `/local/domain/0/libxl/xen-9pfs/pid`) inherit dom0-owned `roperm` or `noperm` (`libxl_create.c:859-879`).
  - `spawn_watch_event` (`libxl_exec.c:320`): all `xspath` targets live under `/local/domain/0/` (dom0-only) or `/dev/null`.
  - `libxl__device_model_version_running` (`libxl_internal.c:389`): reads dom0-only `noperm` `/libxl/<domid>/dm-version`.
  - `libxl__lock_*` / `libxl__ev_slowlock_*` / `libxl__get/set_domain_configuration`: operate strictly on dom0-only `/var/lib/xen/userdata-*` and `/var/run/xen/domid-history*`, with UUID fetched from Xen via `xc_domain_getinfo` (`libxl_dom.c:1264`).
  - Boundary crossed in **Lead: X44-0231-01**: compromised Linux stubdomain (`dm_domid`) communicates over QMP (`vchan-socket-proxy`) with dom0 `libxl`/`virtxend`, stalling or aborting dom0's process-wide toolstack under `CTX_LOCK`.
- Leads: `X44-0231-01`.

## l. Chunk's own XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: rows 16 and 17 list `-` (no historical XSAs touched `tools/libs/light/libxl_exec.c` or `tools/libs/light/libxl_internal.c`).
- Cross-checked related historical libxl QMP/xenstore DoS patterns (e.g., XSA-271 / XSA-276 class unbounded QMP reads -> `QMP_MAX_SIZE_RX_BUF = MB(1)` added to `libxl_qmp.c:93,1612`): verified that capping the single-message rx buffer at 1 MiB did **not** eliminate dom0 CPU/memory DoS because (1) a single <1 MiB JSON array still drives `libxl__ptr_add` into ~1.36e11 linear-scan iterations under `CTX_LOCK`, and (2) `qmp_ev_handle_message` ignores `LIBXL__QMP_MESSAGE_TYPE_EVENT` without freeing `ev->ao->gc`, bypassing the 1 MiB cap across repeated messages (**Lead: X44-0231-01**).
- Leads: `X44-0231-01`.
