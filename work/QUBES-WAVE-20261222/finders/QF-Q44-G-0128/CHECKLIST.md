# Bug-Class Sweep Checklist - Chunk Q44-G-0128

Chunk files (tree `r44`, class `G`, 656 lines, 15 functions):
- `qubes-core-admin/qubes/tools/qmemmand.py:1-344`
- `qubes-core-admin/qubes/tools/qubesd.py:1-113`
- `qubes-core-admin/qubes/tools/qubesd_query.py:1-199`

## a. C memory & integer safety
- **Checked:** All three files are pure Python 3. Checked Python integer/float conversion boundaries, numeric parsing, and partial socket I/O across the chunk:
  - `qmemmand.py:146-169` -> `systemstate.py:452-462` -> `algo.py:37-61`: `sanitize_and_parse_meminfo()` checks only `untrusted_meminfo.isdigit()` and returns `int(untrusted_meminfo) * 1024`. Multiplying a >=306-digit guest-controlled integer by float `CACHE_FACTOR` in `pref_mem()` raises `OverflowError: int too large to convert to float`. **Finding: LEAD Q44-G-0128-01.**
  - `qmemmand.py:194-247` (`QMemmanReqHandler.handle`): single `self.request.recv(1024)` read; only dom0 `root`/`qubes` processes can connect to `/var/run/qubes/qmemman.sock`, and `QMemmanClient` sends short ASCII lines well below 1024 bytes.
  - `qubesd_query.py:75-109` (`qubesd_client`): reads first reply byte with `reader.read(1)` and loops `while not reader.at_eof(): reader.read(4096)` until EOF, handling partial Unix socket reads cleanly.
  - `qubesd_query.py:119-125` (`main`): `--max-bytes` is checked against `MAX_PAYLOAD_SIZE` (`> MAX_PAYLOAD_SIZE`) and allows negative values only if passed on CLI by a dom0 caller (not guest-controlled); with negative `max_bytes`, `range(0, max_bytes)` exits immediately with `No newline found` and non-single-line mode rejects any non-empty payload.
- **Result:** 1 lead (`Q44-G-0128-01`, integer-to-float overflow via unbounded guest `memory/meminfo` in `qmemmand.py:146-169`).

## b. Shared memory & double-fetch
- **Checked:**
  - `qmemmand.py:109-113` (`XSWatcher.domain_list_changed`): reads `/local/domain` and `/local/domain/<domid>/domid`, both dom0-owned XenStore nodes.
  - `qmemmand.py:148-152` (`XSWatcher.meminfo_changed`): reads guest-owned `/local/domain/<domid>/memory/meminfo` once before acquiring `GLOBAL_LOCK`, then passes that snapshot into `system_state.refresh_meminfo()`. Because XenStore read is atomic per node and not re-fetched after validation, there is no TOCTOU bypass of validation; however, reading before `GLOBAL_LOCK` means an out-of-order stale snapshot is not possible (single watch thread), while concurrent `force_refresh_domain_list` is handled under `GLOBAL_LOCK` (`qmemmand.py:157-163`).
  - `qubesd.py:1-113` and `qubesd_query.py:1-199`: no shared memory, Xen grant rings, or double-fetch of guest memory.
- **Result:** Clean for shared-memory/double-fetch bugs.

## c. Path, filename & filesystem safety
- **Checked:**
  - `qmemmand.py:42,317-328`: creates `SOCK_PATH = "/var/run/qubes/qmemman.sock"` with `os.umask(0)` then restores `os.umask(0o077)`. Verified `/var/run/qubes` directory permissions in `core-dom0.spec.in:589` (`0770 root:qubes`) and `linux/system-config/tmpfiles-qubes.conf:1` (`2770 root:qubes`), so the socket is unreachable to unprivileged local users outside group `qubes` and unreachable to guests.
  - `qmemmand.py:60-61` (`get_domain_meminfo_key`): builds `"/local/domain/" + domid + "/memory/meminfo"` using only `domid` entries listed from dom0-owned `/local/domain` that have a dom0-owned `/domid` child (`qmemmand.py:109-113`). Guests cannot create entries under `/local/domain`.
  - `qmemmand.py:265,283`: `--config` defaults to dom0-owned `/etc/qubes/qmemman.conf`.
  - `qubesd.py:70-81` -> `qubes/api/__init__.py:581-647`: creates `/var/run/qubesd.sock`, `/var/run/qubesd.internal.sock`, and `/var/run/qubesd.misc.sock` with `umask(0o007)` and `chgrp qubes`, and checks live listeners before unlinking stale sockets.
  - `qubesd_query.py:9,16-22,84`: `--connect` socket path is passed only by dom0 callers/RPC scripts (`/var/run/qubesd.sock`, `/var/run/qubesd.misc.sock`, `/var/run/qubesd.internal.sock`), never from guest data.
- **Result:** Clean.

## d. Protocol framing & escaping
- **Checked:**
  - `qubesd_query.py:89-93,174-179`: frames request as `f"{args.method}+{args.arg} {args.src} name {args.dest}".encode("ascii") + b"\0" + payload`. Checked whether a guest can inject whitespace, `+`, or NUL into `args.arg`, `args.dest`, or `payload`:
    - `QubesDaemonProtocol.eof_received()` (`qubes/api/__init__.py:399-410`) splits on the first `b"\0"` only (`split(b"\0", 1)`), so NUL bytes inside `payload` cannot affect header parsing.
    - All guest-reachable callers (`qubes.NotifyTools`, `qubes.NotifyUpdates`, `qubes.FeaturesRequest`, `admin.vm.Console`, `admin.vm.volume.Import*`) invoke `qubesd-query` via qrexec; `qrexec-daemon.c:861-879` (`sanitize_name`) replaces every character outside `[A-Za-z0-9_.+-]` in the service/argument string with `_`, preventing space, NUL, or non-ASCII injection into `args.arg`.
    - In `qubesd_query.py:130-156` (`--single-line`, used by `admin.vm.volume.ImportWithSize`), `os.read(0, 1)` reads unbuffered 1 byte at a time until `\n` (0x0A) up to `max_payload_size` (21) bytes, accepting only `0x20 <= b <= 0x7E`. Because `os.read(0, 1)` does not buffer ahead, subsequent `dd` in `admin.vm.volume.Import` reads the exact remaining volume stream without losing or smuggling bytes.
    - In `qubesd_query.py:95-105`: validates first reply byte with `header_data.isdigit()` before writing to stdout.
    - Minor note in `qubesd_query.py:69-72` (`sighandler`): prints `"caught ..., exiting"` to stdout (which could mix with stdout if interrupted by dom0 signal), but callers (`admin.vm.Console`, `admin.vm.volume.Import`) check `--fail` / first NUL-delimited field `!= '0'` and fail closed; guests cannot send signals to dom0 `qubesd-query`.
  - `qmemmand.py:194-247`: internal Unix socket text protocol (`<bytes>`, `<domid>:<bytes> ...`, `save <domid>`, `claim <domid> <bytes>`) reachable only from dom0 `QMemmanClient`.
- **Result:** Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `qmemmand.py`, `qubesd.py`, `qubesd_query.py`: zero `subprocess`, `os.system`, `popen`, `eval`, `exec`, or shell invocations inside the chunk.
  - Checked option injection into `qubesd-query` from dom0 shell callers (`qubes-rpc/*`):
    - `admin.vm.Console:10` uses `--` before positional arguments.
    - `qubes.NotifyTools:3`, `qubes.NotifyUpdates:3`, `qubes.FeaturesRequest:3` pass hardcoded `dom0 ""` after `"$QREXEC_REMOTE_DOMAIN"` (which is a validated Qubes VM name that cannot start with `-`).
    - `admin.vm.volume.Import:48,100` omits `--` before positional arguments, so a policy-allowed caller (`@tag:backup-restore-mgmt` or management VM) can pass `$1` starting with `-` (e.g., `-e`, `--empty`, `-c/path`, `--null`, `--fail`). Traced every flag:
      - Call 1 (`ImportBegin`, line 48) already passes `--null` and either `--empty` (`Import`) or `--single-line --max-bytes=21` (`ImportWithSize`). Passing `-e`/`--empty` to `ImportWithSize` makes `qubesd-query` send an empty payload with `args.arg=""`, which `internal.py:211` immediately rejects (`"" not in self.dest.volumes.keys()`). Passing `-c<path>` causes `argparse` to fail or connect to a non-qubesd socket; connecting to a non-`qubesd.internal.sock` socket cannot produce a `0\0<size> <path>\0` response with a guest-chosen dom0 path because guests cannot create Unix sockets in dom0 and other dom0 sockets (`qubesd.sock`, `qubesd.misc.sock`) reject `internal.vm.volume.ImportBegin` with `ProtocolError` (header `2\0`).
      - Call 2 (`ImportEnd`, line 100) is only reached if Call 1 succeeded, which required `$1` to be a valid volume name in `self.dest.volumes.keys()` (never starting with `-`).
      - Therefore, missing `--` in `admin.vm.volume.Import` is a defense-in-depth hygiene issue in an out-of-chunk wrapper script, not an exploitable vulnerability in `qubesd_query.py`.
  - `qubesd.py:77-78`: reads `os.environ.get("QUBES_LOG_DOM0_CALL")` in dom0 systemd service; `qubesd.py:99` strips `NOTIFY_SOCKET` from `os.environ` before entering the event loop so child processes do not inherit it.
- **Result:** Clean.

## f. Policy, authorization & state machine
- **Checked:**
  - `qmemmand.py:188-254` (`QMemmanReqHandler.handle`): `got_lock` check at lines 206-208 returns on a second request on the same connection, and `finally:` at lines 252-254 still releases `GLOBAL_LOCK` cleanly (the `# XXX something is wrong here: return without release?` comment is obsolete because `finally:` wraps the loop). Notice also in r44 `systemstate.py:100-104` (`save_mem`, outside chunk) there are dom0 functional bugs (`info[0]["domid"] != domid` compares int to str; `info["maxmem_kb"]` indexes a list), which are dom0-only reliability bugs unrelated to untrusted guest input.
  - `qmemmand.py:146-169` (`XSWatcher.meminfo_changed`): when `system_state.refresh_meminfo(domid, untrusted_meminfo_key)` fails inside `do_balance()` because `dom.mem_used` was just overwritten with an oversized integer, the `except:` block at `qmemmand.py:166-167` swallows the exception without rolling back `dom.mem_used`, leaving `system_state.dom_dict[domid].mem_used` permanently poisoned until the guest domain is destroyed. **Finding: LEAD Q44-G-0128-01.**
  - `qubesd.py:33-82`: `--debug` defaults to `False` (so tracebacks are not leaked to untrusted API clients); `qubesd.py` registers `QubesAdminAPI`, `QubesInternalAPI`, and `QubesMiscAPI` on separate sockets with separate `QubesDaemonProtocol` dispatchers.
  - `qubesd_query.py:174-195`: preserves exact `src`, `method`, `dest`, `arg` from dom0 RPC wrappers and returns `returncode` when `--fail` is set; note `qubesd_query.py:191-194` skips `--null` when `--fail` is set (no caller sets both).
- **Result:** 1 state-poisoning lead (`Q44-G-0128-01`).

## g. Network & firewall
- **Checked:** None of the three files configure network interfaces, routing, nftables/iptables rules, conntrack, DNS, or proxies; all communication is over XenStore or local dom0 AF_UNIX sockets.
- **Result:** Not applicable / clean.

## h. Error paths & resource exhaustion
- **Checked:**
  - `qmemmand.py:146-177` (`XSWatcher.meminfo_changed` & `XSWatcher.watch_loop`):
    1. **Persistent global memory-manager DoS via oversized `memory/meminfo` (`qmemmand.py:146-169`):** Guest writes >=306 ASCII digits (well under XenStore's 2048-byte default node quota) to its own `/local/domain/<domid>/memory/meminfo`. `algo.sanitize_and_parse_meminfo()` accepts it, stores `dom.mem_used = int(val) * 1024`, and `do_balance()` raises `OverflowError` in `pref_mem()` (`dom.mem_used * CACHE_FACTOR`). `meminfo_changed` catches and logs the exception (`qmemmand.py:166-167`) without clearing `dom.mem_used`, so `qmemmand` neither recovers nor exits, and every subsequent `do_balance()` and `do_balloon()` (VM start requiring memory reclamation) fails with `OverflowError` until the offending qube is shut down. **Finding: LEAD Q44-G-0128-01.**
    2. **Unthrottled single-threaded watch flood / `GLOBAL_LOCK` starvation & lifecycle watch delay (`qmemmand.py:146-177`):** `XSWatcher.watch_loop()` runs in a single thread and calls `meminfo_changed(domid)` synchronously for every watch event fired on `/local/domain/<domid>/memory/meminfo` (including writes to child nodes under `memory/meminfo/*`, since XenStore watches are recursive on prefixes). Each watch event acquires `GLOBAL_LOCK`, calls `system_state.refresh_meminfo()` -> `do_balance()` (which performs `xc.domain_getinfo()`, `xc.physinfo()`, and XenStore reads for every domain, and can sleep up to `5 * 0.1s = 0.5s` per acceptor in `do_balance()` while holding `GLOBAL_LOCK`), and runs with zero per-domain rate limiting or watch-event coalescing. A compromised guest writing repeatedly to `memory/meminfo` (or alternating valid values / subkeys) floods `qmemmand`'s XenStore watch queue, starves `QMemmanReqHandler.handle` callers waiting on `GLOBAL_LOCK` (blocking `qubesd` VM starts/reboots/preload ballooning), delays `@introduceDomain`/`@releaseDomain` processing queued behind the flood, and drives continuous dom0 CPU/xenstored/syslog overhead. **Finding: LEAD Q44-G-0128-02.**
  - `qmemmand.py:174` (`XSWatcher.watch_loop`): if `self.handle.read_watch()` raises any exception, `watch_loop()` exits the main thread, while the non-daemon `server.serve_forever` thread (`qmemmand.py:343`) stays alive forever, keeping `qmemmand` running without XenStore watches; however, no guest-controlled trigger for a `read_watch()` exception was identified (xenstored is dom0-trusted).
  - `qubesd_query.py:119-167`: strictly bounds memory read from untrusted guest stdin to `MAX_PAYLOAD_SIZE + 1` (65,537 bytes) or `max_bytes` (<= 65,536 bytes), preventing unbounded dom0 memory consumption on `qubes.NotifyUpdates` and `admin.vm.volume.ImportWithSize`.
  - `qubesd.py:101-109`: event loop shutdown closes servers cleanly; no guest-triggerable leak in `qubesd.py` itself.
- **Result:** 2 leads (`Q44-G-0128-01`, `Q44-G-0128-02`).

## i. Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` (`tracker/advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md`) documents the 310-digit `memory/meminfo` `OverflowError` DoS across `qubes/qmemman/algo.py:42-44,56` and `qubes/tools/qmemmand.py:167`. Notably, it remains **unfixed in upstream `r44` and `r43` trees** (no upstream PR merged; only a local tracker patch existed). Recorded as `LEAD Q44-G-0128-01` with explicit duplicate status (`already reported in tracker ADV:06, still unfixed upstream in r44 and r43`).
  - `QubesOS/qubes-core-admin#1006` (closed/withdrawn performance PR: `qmemman: do not re-balance surplus on every meminfo update`) addressed benign surplus rebalancing overhead on normal updates, not adversarial XenStore watch-event flooding / `GLOBAL_LOCK` starvation / recursive subnode watch triggering in `XSWatcher.watch_loop` and `XSWatcher.meminfo_changed`. No tracker advisory or QSB covers `LEAD Q44-G-0128-02`.
  - No historical QSBs or tracker advisories report vulnerabilities in `qubes/tools/qubesd.py` or `qubes/tools/qubesd_query.py`.
- **Result:** 1 already-reported-but-still-unfixed lead (`Q44-G-0128-01`), 1 new DoS lead (`Q44-G-0128-02`).
