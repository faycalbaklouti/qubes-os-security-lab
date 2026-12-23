# Bug-Class Sweep Checklist: Q44-G-0066

Chunk: `Q44-G-0066` | Tree: `r44` | File: `qubes-linux-utils/qmemman/meminfo-writer.c:1-263` (7 functions)

## a. C memory & integer safety
- **Checked:** `meminfo-writer.c:14-24` (globals and `UsedMem`), `meminfo-writer.c:26-110` (`parse`), `meminfo-writer.c:112-120` (`usage`), `meminfo-writer.c:122-132` (`send_to_qmemman`), `meminfo-writer.c:138-146` (`pread0_string`), `meminfo-writer.c:148-174` (`update`), `meminfo-writer.c:176-262` (`main`).
- **Findings:** No cross-boundary security defects. All inputs are local root CLI arguments (`30000 100000` in dom0, `30000 100000 /run/meminfo-writer.pid` in guests) and local domain kernel files (`/proc/meminfo`, `/sys/devices/system/xen_memory/xen_memory0/info/current_kb`).
  - Stack buffers in `update()` (`dom_current_buf[32]`, `dom_current_buf2[32]`, `meminfo_buf[4096]` at `150-152`) are populated only via `pread0_string()` (`138-146`), which reads at most `buf_size - 1` bytes and sets `buf[n] = 0` after checking `n < 0`. `int n` matches `buf_size <= 4096`.
  - Output formatting uses `snprintf` into 4096-byte static buffers (`91`, `102`) for `%lld` (<= 20 bytes) and into `char buf[32]` (`218`) for `%d\n` (<= 12 bytes). Format strings in `usage()` (`114-118`), `send_to_qmemman()` (`125`, `129`), `parse()` (`44`, `91`, `102`), and `main()` (`218`) are all string literals (`-Werror=format=2` enabled in top-level `Makefile`).
  - Arithmetic in `parse()` (`79-104`) operates on KiB memory counts (well within 64-bit signed `long long`); `prev_used_mem` and `prev_used_swap` (`14-15`) are `long` (64-bit on x86_64; would truncate >2 TiB KiB on 32-bit). No division by zero (`10`, `13`, `2` are constants).
  - Heap allocation in `parse()` (`41`) is freed at `update():173` on every iteration (no UAF or double-free).
  - **Local kernel-input robustness defects (non-security, no cross-boundary trigger):**
    - `meminfo-writer.c:41,107-108`: `malloc(sizeof(*data))` return value is not checked for `NULL` before dereference (also introduced in `r44` relative to `r43`).
    - `meminfo-writer.c:43-49`: Loop condition `while (nitems != (1<<6)-1 || !*ptr)` uses `|| !*ptr` instead of `&& *ptr`; `len` is uninitialized before `sscanf` (`44`) and stale/unset on failed conversion (`ret < 1`), allowing `ptr += len` (`46`) to walk past the buffer on empty/truncated/missing-field input; `*(unsigned long long *) ptr` (`49`) violates strict aliasing. Not triggerable across a trust boundary because Linux kernel `/proc/meminfo` always emits all 6 `kB` fields in the first ~600 bytes (already tracked as a local kernel-input robustness issue in `ref/tracker/audit/phase1/linux-utils.md` #5).
    - `meminfo-writer.c:74-76`: `strtoll(dom_current_buf, 0, 10)` does not check `errno`/`endptr` or `< 0`; kernel `current_kb` prints unsigned KiB.

## b. Shared memory & double-fetch
- **Checked:** `meminfo-writer.c:148-174` (`update`), `meminfo-writer.c:122-132` (`send_to_qmemman`), `meminfo-writer.c:239-256` (`xs_domain_open` and `fork`).
- **Findings:** Clean. `meminfo-writer` does not map guest grant pages, vchan rings, or X11 SHM. It only reads local domain `/proc/meminfo` and sysfs `current_kb` (using a double-read `strcmp` stability loop at `154-169` to avoid sampling mid-balloon) and writes ASCII decimal integers to the current domain's own XenStore keys (`memory/meminfo`, `memory/swapinfo`) via `xs_write` (`124`, `128`). On the dom0 consumer side, `qubes-core-admin/qubes/tools/qmemmand.py:148-166`, `qubes/qmemman/algo.py:37-51`, and `qubes/app.py:564-583` treat guest XenStore keys as untrusted (`untrusted_meminfo_key`/`untrusted_value`).

## c. Path, filename & filesystem safety
- **Checked:** `meminfo-writer.c:212-224` (pidfile creation), `meminfo-writer.c:229` (`/proc/meminfo`), `meminfo-writer.c:234` (`/sys/devices/system/xen_memory/xen_memory0/info/current_kb`), systemd units `qubes-meminfo-writer-dom0.service` and `qubes-meminfo-writer.service`, and `qubes-linux-utils/selinux/qubes-meminfo-writer.te`.
- **Findings:** Clean across trust boundaries. `/proc/meminfo` and `/sys/devices/system/xen_memory/xen_memory0/info/current_kb` are fixed literal kernel paths opened `O_RDONLY`. In guest VMs, `argv[3]` is hardcoded to `/run/meminfo-writer.pid` (systemd) or `/var/run/meminfo-writer.pid` (legacy sysvinit) in root-owned `0755` `/run`; in dom0, `argc == 3` skips pidfile creation entirely. Note locally that `open(argv[3], O_CREAT | O_TRUNC | O_WRONLY, 0666)` (`212`) lacks `O_NOFOLLOW`/`O_CLOEXEC` and relies on umask (0022 -> 0644), which is harmless in root-owned `/run`.

## d. Protocol framing & escaping
- **Checked:** `meminfo-writer.c:91,102` (`snprintf` formatting), `meminfo-writer.c:124,128` (`xs_write` payload and length), `meminfo-writer.c:218-219` (pidfile formatting).
- **Findings:** Clean. XenStore values written by `send_to_qmemman()` are strictly decimal `%lld` strings without newlines or delimiters, matching the `isdigit()` check in `qubes-core-admin/qubes/qmemman/algo.py:42` and `qubes/app.py:578`. No XML, desktop-file, regex, or escaping protocol is handled.

## e. Command & option injection (Shell/C/Python)
- **Checked:** `meminfo-writer.c:1-263` (all function calls and env/argv handling).
- **Findings:** Clean. No `system()`, `popen()`, `exec*()`, or environment variable reads exist in `meminfo-writer.c`. CLI arguments are parsed with `atoi()` (`184,186`) or used as the root-configured pidfile path (`212`).

## f. Policy, authorization & state machine
- **Checked:** `meminfo-writer.c:19,134-136,190-226,244-261` (fork, signal wait, dom0 vs guest mode), `qubes-core-qrexec/agent/qrexec-agent.c:432-462,745-751` (`wake_meminfo_writer`), `qubes-core-qrexec/systemd/qubes-qrexec-agent.service`, `qubes-linux-utils/qmemman/qubes-meminfo-writer*.service`, `qubes-core-admin/qubes/vm/qubesvm.py:3261-3270`, `qubes-core-admin/qubes/ext/services.py:109-158`.
- **Findings:** Clean across trust boundaries. `meminfo-writer` enforces no cross-qube policy and accepts no cross-qube requests.
  - In guests (`argc == 4`), `qrexec-agent` sends `SIGUSR1` at most once (`meminfo_write_started = 1` in `qrexec-agent.c:461`) on the first qrexec request (from dom0 at VM boot), carrying no payload.
  - **Local reliability race (non-security):** In `meminfo-writer.c:196-225`, the parent writes the child's PID to `/run/meminfo-writer.pid` before the child executes `sigprocmask` (`204`) and `signal(SIGUSR1, usr1_handler)` (`206`). Also `usr1_received` (`19`) is `int` rather than `volatile sig_atomic_t`. Under systemd defaults, `qubes-meminfo-writer.service` runs `Before=systemd-user-sessions.service` while `qubes-qrexec-agent.service` runs `After=xendriverdomain.service systemd-user-sessions.service`; even if triggered, the only impact is that the VM stops dynamic memory reporting (local reliability only, no privilege escalation or cross-qube effect).
  - In dom0 (`argc == 3`), `xs_domain_open()` and one initial `update()` run before `fork()` (`239-254`), after which the parent immediately calls `exit(0)` without touching `xs` again (and `xs_watch()` is never called, so libxenstore spawns no background thread across `fork()`).

## g. Network & firewall
- **Checked:** `meminfo-writer.c:1-263`.
- **Findings:** Not applicable / clean. `meminfo-writer.c` performs no networking, socket routing, or firewall operations (only `libxenstore` communication with local `xenstored` and local syslog).

## h. Error paths & resource exhaustion
- **Checked:** `meminfo-writer.c:41,124-131,140-144,154-173,196-256`.
- **Findings:** Clean across trust boundaries.
  - Every `malloc()` in `parse()` (`41`) is matched by `free()` in `update()` (`173`); no FD leaks (only `meminfo_fd`, `dom_current_fd`, `xs` kept open for daemon lifetime; pidfile `fd` closed at `224`).
  - On `pread`, `open`, `write`, `fork`, `xs_domain_open`, or `xs_write` failure, the process logs/prints the error and exits (`exit(1)`), and parent kills child (`kill(pid, 9)`) if pidfile creation/write fails (`215`, `221`).
  - Considered whether an untrusted guest could wedge dom0's `update()` consistency loop (`156-169`) by forcing continuous dom0 ballooning via XenStore `memory/meminfo` writes: not viable because `qmemmand` throttles balancing (`is_balance_req_significant` > 50 MB and `BALLOON_DELAY = 0.1s` in `systemstate.py`), Xen balloon adjusts pages in discrete workqueue steps, and consecutive `pread` calls take tens of microseconds, allowing `strcmp(dom_current_buf, dom_current_buf2) == 0` to succeed.
  - Considered whether `pread` could return `EINTR`: `signal()` on glibc installs `SA_RESTART`, and dom0 mode (`argc == 3`) never installs `usr1_handler`.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, `/srv/lanes/qubeswave/r43-delta.tsv`, and diff against `trees/r43/qubes-linux-utils/qmemman/meminfo-writer.c`.
- **Findings:**
  - No historical QSB targets `meminfo-writer.c` (QSB-014 and QSB-118 in `qubes-linux-utils` targeted `qrexec-lib/unpack.c` and `pack.c`).
  - Prior tracker entries relevant to `meminfo-writer.c` and `qmemman`:
    - `ref/tracker/audit/phase1/linux-utils.md` (#5): already documented `meminfo-writer.c:43-49` (`while (nitems != (1<<6)-1 || !*ptr)`, uninitialized `len`, strict-aliasing cast) explicitly as a local kernel-input robustness issue, not a XenStore injection / security vulnerability.
    - `QubesOS/qubes-linux-utils#155` (merged PR): `perf(meminfo-writer): do not rewrite swapinfo on every sample` (`prev_used_swap = -1` and `used_swap_change_threshold` change present in `r44`).
    - `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` and `QubesOS/qubes-core-admin#1006`: targeted dom0 `qmemman` (`algo.py`/`systemstate.py`), not `meminfo-writer.c`.
  - Delta `r43` -> `r44`: `r44` added `swapinfo` reporting (`UsedMem` struct allocated with unchecked `malloc`, `used_swap_buf[4096]`, `prev_used_swap = -1`, `used_swap_change_threshold`, second `xs_write` for `"memory/swapinfo"`) and replaced `sprintf` with `snprintf` (`91`, `102`, `218`). None of these changes introduce a cross-boundary vulnerability.
