# Summary: XF44-0231 (Chunk X44-0231)

Chunk: `X44-0231` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | Class: `G` (`G11 dom0 tools`)
Files reviewed:
- `tools/libs/light/libxl_exec.c:1-398` (13 functions)
- `tools/libs/light/libxl_internal.c:1-807` (37 functions)

## Counts
- Total functions: `50`
- `clean`: `47`
- `lead`: `2`
- `unreachable`: `1` (`tools/libs/light/libxl_internal.c:libxl__dirname`, compiled `_hidden` helper with zero callers across `r44/tools/`)
- `not-built`: `0` (all 50 functions have `built=yes`)
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X44-0231 LEDGER.tsv` -> `OK X44-0231 rows=50`

## Leads by confidence
1. **High confidence (`defect: high`, `trigger under Qubes defaults: high`) — `X44-0231-01`**
   - `tools/libs/light/libxl_internal.c:56` (`libxl__ptr_add`): Linear scan from index `0` on every mini-GC pointer registration (`for (i = 0; i < gc->alloc_maxsize; i++)`) yields O(N^2) time complexity under `CTX_LOCK`. A compromised PV64 Linux stubdomain (default for HVM qubes such as `sys-net` and `sys-usb`, connected via `vchan-socket-proxy`) can trigger this via any dom0 QMP call (`qmp_ev_callback_readable` -> `qmp_ev_get_next_msg` -> `libxl__json_parse` -> `libxl__json_object_alloc` -> `libxl__zalloc` -> `libxl__ptr_add`) with a single `< 1 MiB` QMP JSON array (~5e5 elements -> >1e11 iterations) or accumulate pointers unboundedly across repeated ignored `LIBXL__QMP_MESSAGE_TYPE_EVENT` messages until dom0 `virtxend`/`libxl` locks up under `CTX_LOCK` or aborts at `libxl_internal.c:63` (`assert`) / `libxl_internal.c:66` (`libxl__alloc_failed`). Identical in `r43` and unfixed in newest upstream `xen` (`119f9b8f47`).
2. **Low-trigger / high-defect (`defect: high`, `trigger under Qubes defaults: low`) — `X44-0231-02`**
   - `tools/libs/light/libxl_internal.c:231` (`libxl__logv`): On `vasprintf()` failure (`rc < 0`, e.g., dom0 OOM including calls from `libxl__alloc_failed`), `goto x;` skips `fileline[0] = 0;` (`:233`) and `domain[0] = 0;` (`:237`), passing two uninitialized 256-byte stack buffers as `%s` arguments to `xtl_log` (`:241-244`). Identical in `r43` and unfixed in newest upstream `xen` (`119f9b8f47`).

## Reachability check against `scope.tsv`
- `tools/libs/light/libxl_exec.c`: `scope.tsv` labels it class `G` for reading guest/stubdom/driver-domain xenstore nodes or QMP replies. This note is overbroad for `libxl_exec.c`: all 5 `libxl__spawn_spawn` callers watch only dom0-owned paths (`/local/domain/0/device-model/...`, `/local/domain/0/libxl/xen-9pfs/state`, or `/dev/null`), `libxl__spawn_record_pid` writes only dom0-owned `roperm`/`noperm` paths, and QMP callbacks calling `libxl__spawn_initiate_{detach,failure}` apply only to local dom0 QEMU, not Qubes Linux stubdomains. The only indirect stubdom influence is waitpid `status` if dom0's `vchan-socket-proxy` exits during startup.
- `tools/libs/light/libxl_internal.c`: Class `G` is accurate, specifically because the mini-GC allocator/tracker (`libxl__ptr_add`, `libxl__zalloc`, `libxl__realloc`, etc.) and logging (`libxl__logv`) process stubdomain QMP JSON replies and xenstore reads, whereas its own xenstore/MAC/lock helpers (`libxl__device_model_version_running`, `libxl__parse_mac`, `libxl__lock_*`, `libxl__ev_slowlock_*`, `libxl__*domain_configuration`) operate only on dom0-private `/libxl/` and `/var/lib/xen/` data.

## Notable non-security dom0-only bugs observed (no untrusted attacker impact)
- `tools/libs/light/libxl_exec.c:356-372` (`spawn_middle_death`): compares raw `waitpid` `status` instead of `WEXITSTATUS(status)` against `<= 127` and `< 255`, silently dropping error logs for non-zero startup exit codes/signals (still sets `ss->rc = ERROR_FAIL`).
- `tools/libs/light/libxl_exec.c:240` (`libxl__spawn_spawn`): calls `exit(255)` instead of `_exit(255)` in the middle forked process on inner `fork()` failure.
- `tools/libs/light/libxl_internal.c:459` (`libxl__lock_file`): error path calls `libxl__unlock_file(lock)`, unlinking `lock->path` even when the lock was never acquired.
- `tools/libs/light/libxl_internal.c:493-499` (`libxl__lock_domain_userdata`): missing NULL check on `lock` from `libxl__lock_file` before `libxl__unlock_file(lock)` when `libxl_domain_info` also fails (NULL dereference).
- `tools/libs/light/libxl_internal.c:696` (`ev_lock_prepare_fork`): `break;` inside `switch (errno)` exits only the `switch`, not the enclosing `while (flock(fd, LOCK_EX))` loop, causing an infinite loop on non-`EINTR` `flock` errors in the child.
- `tools/libs/light/libxl_internal.c:323-331` (`libxl__parse_mac`): does not reject trailing bytes after a 6th colon or `+`/`-`/whitespace prefixes accepted by `strtol` (dom0-only inputs).
- `tools/libs/light/libxl_internal.c:360-376` (`libxl__init_recursive_mutex`): calls `pthread_mutexattr_destroy(&attr)` on uninitialized `attr` if `pthread_mutexattr_init` fails, and passes `errno` via `LOGE` instead of pthread return codes.
- `tools/libs/light/libxl_internal.c:524,560` (`libxl__get_domain_configuration`, `libxl__set_domain_configuration`): pass negative libxl error code `rc` as `errnoval` to `LOGEVD`.

## Model record (from session transcript)
- Session file: `/root/.omo/agent/sessions/--srv-lanes-XF44-0231--/2026-12-21T04-18-44-928Z_01a296d2-c440-7c9d-9d81-10973447a8c2.jsonl`
- Refusal fallbacks: none (all assistant turns ran on the same model).
- Steps performed and model used:
  - Source review, caller/input tracing, and ledger recording (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
  - Twelve bug-class checks (`CHECKLIST.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
  - Lead analysis, Qubes default verification, duplicate search, `r43` comparison, and variant search (`FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
  - Gate verification (`ledger_check.py`) and summary/status delivery (`SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
  - Patches / lab tests / public prose: none (source-review-only lane).
