# Bug-Class Sweep: Q43-D-0031 (`qubes-linux-utils/qmemman/meminfo-writer.c:1-234`)

Scope: `r43/qubes-linux-utils/qmemman/meminfo-writer.c` (234 lines, 7 functions), compared against `r44/qubes-linux-utils/qmemman/meminfo-writer.c` (263 lines) and cross-checked with `qubes-meminfo-writer.service`, `qubes-meminfo-writer-dom0.service`, `qubes-core-qrexec/agent/qrexec-agent.c:432-462,747`, and `qubes-core-admin/qubes/tools/qmemmand.py` + `qubes/qmemman/algo.py`.

## a. C memory and integer safety
- `parse` (`meminfo-writer.c:19-85`):
  - Checked buffer bounds (`meminfo_buf[4096]` from `update:123`, `outbuf[4096]` at `parse:22`, `sprintf(outbuf, "%lld", used_mem)` at `parse:81` writes <= 21 bytes).
  - Checked arithmetic (`used_mem = MemTotal - Buffers - Cached - MemFree + SwapTotal - SwapFree` at `parse:65-66`, `used_mem < 0` check at `parse:67`, `(MemTotal+12)/13` at `parse:75`): 64-bit `long long` kB values from kernel cannot overflow on realistic RAM; `prev_used_mem` (`meminfo-writer.c:14`) is 64-bit `long` on x86_64.
  - Local C-hygiene defects confirmed (no cross-boundary trigger): line 31 `while (nitems != (1<<6)-1 || !*ptr)` uses `|| !*ptr` instead of `&& *ptr`; `int len` (line 24) is uninitialized before `sscanf(ptr, "%*s %lld kB\n%n", &val, &len)` (line 33) and unchanged when a line fails to match before `%n`; line 37 `*(unsigned long long *)ptr` violates strict aliasing and alignment. On Linux kernels (`fs/proc/meminfo.c`), all six required fields appear in ` kB` within the first ~500 bytes before any non-`kB` line, and no untrusted qube controls `/proc/meminfo`.
- `pread0_string` (`meminfo-writer.c:109-117`):
  - `pread(fd, buf, buf_size - 1, 0)` bounds reads and NUL-terminates `buf[n] = 0` after `n < 0` check; all callers pass fixed buffers of 32 or 4096 bytes.
- `main` (`meminfo-writer.c:189`):
  - `sprintf(buf, "%d\n", pid)` into `char buf[32]` fits any 32-bit `pid_t` (max 13 bytes; updated to `snprintf` in `r44:218`).
- `usage` (`meminfo-writer.c:87-95`), `send_to_qmemman` (`meminfo-writer.c:97-103`), `usr1_handler` (`meminfo-writer.c:105-107`):
  - Constant format strings only; `usr1_received` (`meminfo-writer.c:17`) is plain `int` rather than `volatile sig_atomic_t` (local C hygiene only; `sigsuspend()` at line 179 provides an external call barrier).
- Result: No cross-boundary security defects.

## b. Shared memory and double-fetch
- `update` (`meminfo-writer.c:126-141`): reads `/sys/devices/system/xen_memory/xen_memory0/info/current_kb` before and after `/proc/meminfo` and loops until consecutive `current_kb` strings match via `strcmp()`. No Xen grant rings, X11 SHM, or guest-writable shared memory are accessed.
- `send_to_qmemman` (`meminfo-writer.c:99`): writes only to the domain's own XenStore key `memory/meminfo` (in dom0 `/local/domain/0/memory/meminfo`; in guests `/local/domain/<domid>/memory/meminfo`, which `qmemmand` treats as untrusted).
- Result: Clean.

## c. Path, filename and filesystem safety
- `main` (`meminfo-writer.c:183`): `open(argv[3], O_CREAT | O_TRUNC | O_WRONLY, 0666)` lacks `O_NOFOLLOW` and passes mode `0666`.
  - In dom0 (`qubes-meminfo-writer-dom0.service:9`), `argc == 3` so this branch is not executed.
  - In guests (`qubes-meminfo-writer.service:8`), `argv[3]` is `/run/meminfo-writer.pid` inside root-owned `/run` (`0755`) under systemd default `UMask=0022` (resulting mode `0644`); no cross-boundary attacker writes to `/run`.
- `main` (`meminfo-writer.c:200,205`): fixed kernel paths `/proc/meminfo` and `/sys/devices/system/xen_memory/xen_memory0/info/current_kb` opened read-only.
- Result: Clean (pidfile flags are local hygiene only).

## d. Protocol framing and escaping
- `parse` (`meminfo-writer.c:81`) formats a single non-negative decimal integer (`"%lld"`) into `outbuf`, written verbatim to XenStore `memory/meminfo` (`send_to_qmemman:99`).
- Dom0 consumer `qubes-core-admin/qubes/qmemman/algo.py:37-44` (`sanitize_and_parse_meminfo`) checks `untrusted_meminfo.isdigit()` before `int(...) * 1024`.
- No escaping, shell, XML, or delimiter-framed protocol is constructed from untrusted data.
- Result: Clean.

## e. Command and option injection
- No `system()`, `popen()`, `exec*()`, or environment variable reads exist in `meminfo-writer.c`.
- `argv[1]` and `argv[2]` (`main:156-159`) are parsed with `atoi()` and required `> 0`; both come from static systemd units (`30000 100000`) or root SysV init script (`qubes-core-agent-linux/vm-init.d/qubes-core:34`).
- Result: Clean.

## f. Policy, authorization and state machine
- Trust boundary placement:
  - In dom0 (`qubes-meminfo-writer-dom0.service`): runs as root with static args (`argc == 3`), reading only dom0 kernel counters and writing `/local/domain/0/memory/meminfo`.
  - In guests (`qubes-meminfo-writer.service`): runs inside the guest (attacker side for `guest -> dom0`); `qrexec-agent` sends `SIGUSR1` once via `wake_meminfo_writer()` (`qubes-core-qrexec/agent/qrexec-agent.c:432-462,747`).
  - Systemd ordering: `qubes-meminfo-writer.service:4` has `Before=systemd-user-sessions.service`, whereas `qubes-qrexec-agent.service:3` has `After=xendriverdomain.service systemd-user-sessions.service`, so `meminfo-writer` forks and writes its pidfile before `qrexec-agent` starts.
- XenStore permissions on `/local/domain/<domid>/memory/meminfo` are set to the guest's own domain by `qubes-core-admin/qubes/vm/qubesvm.py:2835-2837`.
- Result: Clean.

## g. Network and firewall
- `meminfo-writer.c` does not perform network I/O, socket serving, DNS, routing, or nftables/iptables manipulation.
- Result: Clean (not applicable).

## h. Error paths and resource exhaustion
- `update` (`meminfo-writer.c:129-141`): unbounded `for(;;)` waits for two consecutive `current_kb` reads to match. Even when dom0 balloons in response to guest memory updates, Xen's `xen-balloon` workqueue updates `current_kb` far slower than back-to-back microsecond `pread()` calls, so an untrusted qube cannot keep dom0's `meminfo-writer` spinning.
- `send_to_qmemman` (`meminfo-writer.c:99-101`): exits on `xs_write` failure (`qubes-meminfo-writer-dom0.service` has no `Restart=`). Dom0 is exempt from XenStore quotas and owns `/local/domain/0/memory/meminfo`, so guests cannot trigger `xs_write` failure in dom0.
- `main` (`meminfo-writer.c:167-196`): local startup race where parent writes pidfile before child runs `sigprocmask()` and `signal(SIGUSR1, usr1_handler)`; guarded in normal boot by systemd unit ordering (`Before=systemd-user-sessions.service`), and failure only disables balloon reporting for that guest without cross-boundary impact.
- `main` (`meminfo-writer.c:210-225`): in `argc == 3` mode (dom0), parent calls `xs_domain_open()` and `update()`, then forks and exits immediately while only the child uses `xs` afterwards.
- Result: Clean (no cross-boundary DoS or resource exhaustion).

## i. Historical QSB and duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - No historical QSB targets `meminfo-writer.c`.
  - Prior tracker audit (`ref/tracker/audit/phase1/linux-utils.md` F5; `ref/tracker/verification/verified-patches/saturation/coverage-ledgers/s6-ipc-unpacker-usb-auth-coverage.md` S6-07b; `ref/tracker/patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-linux-utils-r43.patch`) already recorded and classified the `parse()` `|| !*ptr`, uninitialized `len`, and unaligned cast defects as non-QSB local C hygiene only.
  - Prior submissions (`QubesOS/qubes-linux-utils#155` on `r44` swapinfo writes; `QubesOS/qubes-core-admin#1006` on `qmemman` rebalancing) are performance-only and distinct.
- Comparison against `r44/qubes-linux-utils/qmemman/meminfo-writer.c`:
  - `r44` adds `UsedMem` heap allocation (`malloc` without NULL check at `r44:41`, local OOM only), `memory/swapinfo` reporting (`r44:96-105,128-131`), and `snprintf` (`r44:91,102,218`), while retaining the same `parse()` loop condition/uninitialized `len`/cast and `main()` fork/SIGUSR1 structure.
- Cross-repo index checks (`qubesidx.py similar` on `r43:qubes-linux-utils/qmemman/meminfo-writer.c:parse` and `qubesidx.py query` on sscanf/proc parsing and pidfile/SIGUSR1 races) showed no cross-boundary variants originating from `meminfo-writer.c`.
