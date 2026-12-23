# Security Audit Findings: Q44-G-0052

Target chunk: `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:1-151` (`r44`).

---

## LEAD Q44-G-0052-01 | qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:67 | Unbounded 65 KB policy-file and unrotated log growth enables persistent dom0 disk/RAM exhaustion and system-wide qrexec DoS

### Trust boundary and call chain
- **Trust boundary:** `USBVM -> dom0` (or `guest -> dom0` for any backend qube permitted to call `policy.RegisterArgument` for even a single specific service, such as `sys-usb` under Qubes Global Config's U2F/CTAP proxy registration policy).
- **Call chain:**
  1. Untrusted backend qube sends `MSG_TRIGGER_SERVICE`/`MSG_TRIGGER_SERVICE3` to `qrexec-daemon` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1466-1525`).
  2. `qrexec-policy-daemon` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:82-135` -> `qrexec_policy_exec.py:322-370`) matches a standard single-service policy rule (for example, `policy.RegisterArgument +u2f.Authenticate sys-usb @anyvm allow target=dom0` written by `qubes_config/global_config/usb_devices.py:604-633`, or the docstring example `policy.RegisterArgument +example.Perform backendvm @anyvm allow,target=dom0`).
  3. `handle_execute_service_child()` -> `run_qrexec_to_dom0()` -> `exec_qubes_rpc2()` (`daemon/qrexec-daemon.c:1235-1258`, `daemon/qrexec-daemon-common.c:503-563`, `libqrexec/exec.c:130-165`) executes `/etc/qubes-rpc/policy.RegisterArgument` in dom0 with the caller's vchan data stream connected to stdin.
  4. `main()` (`qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:90-147`) reads up to `MAX_ARGUMENT_LEN` (65,000 bytes) from stdin, appends a 65 KB rule to `/etc/qubes/policy.d/60-registered-arguments.policy`, and logs the full 65,000-byte argument at `WARNING` (or `ERROR` on duplicate) to `/var/log/qubes/policy-register.log`.
  5. Every append triggers `pyinotify` `IN_MODIFY` in `PolicyWatcher` (`qubes-core-qrexec/qrexec/policy/utils.py:114-115`), marking `PolicyCache.outdated = True`, so the next qrexec request from any qube synchronously re-parses the entire `60-registered-arguments.policy` inside single-threaded `qrexec-policy-daemon` (`qrexec/policy/utils.py:100-104`, `qrexec/policy/parser.py:2111-2127`) and linearly scans all appended rules before reaching `90-default.policy` (`qrexec/policy/parser.py:1877-1883`).

### Vulnerable code and mechanics
The attacker controls the stdin payload (up to 65,000 ASCII bytes from `[A-Za-z0-9-._+]`) and the number and rate of `policy.RegisterArgument` invocations.

```python
# qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:63-70
POLICY_FILE = POLICYPATH / '60-registered-arguments.policy'
POLICY_RULE = '{service} +{argument} {frontend} {backend} allow\n'

# core-qrexec/qrexec-lib/qrexec.h
MAX_ARGUMENT_LEN = 65000

# core-qrexec/daemon/qrexec-daemon.c
VALID_CHARS = set(map(ord, string.ascii_letters + string.digits + '-._+'))
```

```python
# qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:92-95
    logging.basicConfig(
        level=logging.WARNING,
        filename='/var/log/qubes/policy-register.log',
        format='%(asctime)s %(message)s')
```

```python
# qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:130-147
    with _lock():
        # check if the argument isn't registered already
        policy = FilePolicy()
        for rule in policy.rules:
            if rule.service == rpcname and rule.argument == "+" + argument:
                die('%s: %s → %s %s argument failed: argument already registered',
                    rpcname, frontend, backend, argument)
        with open(str(POLICY_FILE), 'a') as file:
            rule = POLICY_RULE.format(
                service=rpcname,
                argument=argument,
                frontend=frontend,
                backend=backend)
            logging.warning('%s: %s → %s %s argument allowed',
                rpcname, frontend, backend, argument)
            logging.debug('%s: %s → %s %s adding rule %r',
                rpcname, frontend, backend, rule)
            file.write(rule)
```

Two tightly coupled unbounded-resource paths occur in `main()`:
1. **Persistent policy-file bloat and `qrexec-policy-daemon` OOM/stall:** There is no cap on rule count, per-backend registrations, or `60-registered-arguments.policy` file size. In `r44`, raising `MAX_ARGUMENT_LEN` from `64` to `65000` allows ~65 KB per rule (~1,015x amplification over `r43`). Appending thousands of unique 65 KB rules writes hundreds of MB directly to dom0 `/etc/qubes/policy.d/60-registered-arguments.policy` (which persists across backend VM restarts, disposable `sys-usb` destruction, and dom0 reboots). Each reload in single-threaded `qrexec-policy-daemon` parses the full file into Python `Rule` objects in dom0 RAM, stalling every qrexec decision across all qubes or triggering dom0 OOM. Because `60-registered-arguments.policy` sorts lexicographically ahead of `90-default.policy` and `90-admin-default.policy`, `AbstractPolicy.find_matching_rule()` linearly scans all injected rules on every default qrexec call on the system. While `policy.RegisterArgument` parses the bloated `FilePolicy()` inside `_lock()`, it also holds `flock(LOCK_EX)` on `/etc/qubes/policy.d`, blocking `PolicyAdmin` (`policy.Get`/`Replace`/`Remove`, Global Config, `qubes-policy-editor`).
2. **O(1) unrotated dom0 log flood:** Even after registering only one 65,000-byte argument (keeping `FilePolicy()` tiny and fast), repeating calls with that same argument hits line 135 (`die(..., argument)` -> `logging.error`), appending 65 KB per invocation to `/var/log/qubes/policy-register.log`. Neither `qubes-core-qrexec` nor `qubes-core-admin` defines any logrotate rule for `/var/log/qubes/policy-register.log`, so the attacker can rapidly exhaust dom0's root filesystem.

### Preconditions and unverified assumptions
- **Preconditions:** `policy.RegisterArgument` is denied by default (`qubes-core-admin/qubes-rpc-policy/90-default.policy:14-15`). Exploitation requires at least one qube to be permitted to call `policy.RegisterArgument` for any service (the standard opt-in Qubes OS configuration is enabling U2F/CTAP key registration in Qubes Global Config, which grants `sys-usb` `policy.RegisterArgument +u2f.Authenticate sys-usb @anyvm allow target=dom0` — the exact deployment scenario covered by `QSB-099`). Unlike `LEAD Q44-G-0052-04`, no misconfigured wildcard policy is required.
- **Unverified assumptions:** Exact wall-clock rate and dom0 OOM threshold in a live R4.4 dom0 (depends on dom0 RAM allocation, root LV free space, and `qrexec-daemon` spawn throughput); code inspection confirms zero size, count, or rate caps and zero logrotate configuration in `r44`.

### Decisive verification observation
- In an isolated test with a narrow single-service allow rule (`policy.RegisterArgument +test.Service backend @anyvm allow target=dom0`) and a scratch policy/log directory:
  1. Registering `N` distinct 65,000-byte arguments succeeds with exit 0 for every call, growing `60-registered-arguments.policy` linearly by ~65 KB per call with no cap and increasing `FilePolicy()` load time and RSS inside `qrexec-policy-daemon` proportionally;
  2. Repeating calls with one already-registered 65,000-byte argument returns exit 1 and appends ~65 KB per call to `/var/log/qubes/policy-register.log` without bound.

### Duplicate check
- **New (not previously reported).** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-099` was a leftover stdout debug print leaking policy contents (fixed).
  - `QubesOS/qubes-issues#11378` and `QubesOS/qubes-core-qrexec#262` only report unvalidated `rpcname` syntax errors (`+`/empty service name under wildcard rules) and `0600` creation permissions; PR `#262` only adds `Rule.from_line()` and leaves `MAX_ARGUMENT_LEN = 65000`, unbounded policy appends, and unbounded 65 KB log writes unchanged.
  - `AUDIT:exp-u44-2026-12-14` audited `qubes-app-u2f` (`ctap.*` request size on R4.3.2 where `MAX_ARGUMENT_LEN` was 64), not `policy.RegisterArgument`.

### Comparison with `r43`
- **Present in `r43` at ~1,000x lower amplification:** `r43` (`qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:67`) has `MAX_ARGUMENT_LEN = 64` (vs `65000` in `r44`, changed by commit `662cbf0`). Both trees lack rule-count/file-size limits and log truncation/rotation, so `r43` is structurally vulnerable at ~100 bytes/call while `r44` amplifies per-call policy and log growth by ~1,015x.

### Cross-repo variant check
- Ran `qubesidx.py similar 'r44:qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:main' -k 10` and `qubesidx.py query 'unbounded append to dom0 policy file or log file from qrexec service without size limit or atomic rename' -k 10`.
- Checked top hits:
  - `qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:main` (lines 37-80): reads full `sys.stdin.buffer.read()` into memory, but `policy.Replace`/`Remove` require full policy-admin privilege (`90-admin-policy-default.policy` warns these give full dom0 control) and logs only service/argument/source (not full payload) to `policy-admin.log`.
  - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:allow_usb_service` (lines 496-513): dom0-internal context manager writing a short single-line temporary policy in `/run/qubes/policy.d` and unlinking it in `finally`; not directly callable in an unbounded loop by an untrusted guest.
  - `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:create_default_policy` (lines 39-41): unused legacy helper writing fixed `DEFAULT_POLICY`.
  - No other dom0 qrexec service in `r44` appends attacker-controlled 65 KB lines to `/etc/qubes/policy.d` or logs full 65 KB stdin payloads to an unrotated dom0 log file.

### Confidence
- **High.** Every step of the data flow, the 65,000-byte limit, the absence of count/size/rate limits and logrotate rules, the `PolicyWatcher` synchronous reload, the `60-` vs `90-` ordering, and the linear scan in `AbstractPolicy.find_matching_rule()` are directly verified in `r44` source.

---

## LEAD Q44-G-0052-02 | qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:137 | Non-atomic direct append to 60-registered-arguments.policy can leave a truncated rule on ENOSPC or interruption and break all qrexec calls system-wide

### Trust boundary and call chain
- **Trust boundary:** `USBVM -> dom0` (or `guest -> dom0` for any backend qube permitted a single-service `policy.RegisterArgument` rule).
- **Call chain:**
  1. Permitted backend qube invokes `policy.RegisterArgument+<service>` via `qrexec-daemon` -> `exec_qubes_rpc2()` -> `policy.RegisterArgument:main()` (`qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:90-147`).
  2. `main()` acquires `_lock()` (line 130), validates via `FilePolicy()` (line 132), and opens `/etc/qubes/policy.d/60-registered-arguments.policy` directly in append mode (`open(str(POLICY_FILE), 'a')`, line 137) and calls `file.write(rule)` (line 147) without writing to a temporary file, calling `fsync()`, or using atomic `os.rename()`.
  3. On `IN_MODIFY`, `qrexec-policy-daemon` (`qrexec/policy/utils.py:100-115`) reloads `FilePolicy()` without acquiring `_lock()`, and on any `PolicySyntaxError` (`qrexec/policy/parser.py:1532`), `qrexec_policy_exec.py:372-374` returns `result=deny` for every qrexec call from every qube on the system.

### Vulnerable code and mechanics
```python
# qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:130-147
    with _lock():
        # check if the argument isn't registered already
        policy = FilePolicy()
        for rule in policy.rules:
            if rule.service == rpcname and rule.argument == "+" + argument:
                die('%s: %s → %s %s argument failed: argument already registered',
                    rpcname, frontend, backend, argument)
        with open(str(POLICY_FILE), 'a') as file:
            rule = POLICY_RULE.format(
                service=rpcname,
                argument=argument,
                frontend=frontend,
                backend=backend)
            logging.warning('%s: %s → %s %s argument allowed',
                rpcname, frontend, backend, argument)
            logging.debug('%s: %s → %s %s adding rule %r',
                rpcname, frontend, backend, rule)
            file.write(rule)
```

Unlike `PolicyAdmin._common_replace()` (`qubes-core-qrexec/qrexec/policy/admin.py:242-251`), which writes the complete new file to a temporary path and atomically replaces the target via `rename()`, `policy.RegisterArgument` appends directly to the live `/etc/qubes/policy.d/60-registered-arguments.policy`. In `r44`, a single formatted rule is up to ~65,040 bytes (~16 4 KiB filesystem blocks). If dom0's root filesystem has less than ~65 KB free (a state the same attacker can induce via `LEAD Q44-G-0052-01` using `policy-register.log` or `60-registered-arguments.policy`), or if the process is terminated mid-write, `write(2)` can write a partial prefix (e.g., `u2f.Authenticate +AAAA...`) before failing with `ENOSPC`. That partial line has fewer than 5 fields (`wrong number of fields` in `Rule.from_line()`, `qrexec/policy/parser.py:1530-1535`), permanently poisoning `/etc/qubes/policy.d/60-registered-arguments.policy` so `qrexec-policy-daemon` denies every inter-qube and VM-to-dom0 qrexec call across the entire system even after disk space is later freed, until an administrator manually edits or removes the file in dom0. (Additionally, `PolicyCache.get_policy()` does not hold `_lock()`, so any non-atomic multi-write update to `60-registered-arguments.policy` can transiently expose a half-written line to `qrexec-policy-daemon`.)

### Preconditions and unverified assumptions
- **Preconditions:** Same as `LEAD Q44-G-0052-01` (at least one qube allowed to call `policy.RegisterArgument`, such as `sys-usb` under Global Config's U2F/CTAP registration rule), plus reaching low free disk space (`0 < free_bytes < ~65040`) on dom0's filesystem (achievable by the same attacker via `LEAD Q44-G-0052-01`) or interrupting the write.
- **Unverified assumptions:** Exact short-write behavior under `ENOSPC` depends on the dom0 root filesystem (ext4/XFS/Btrfs/thin-LVM allocation granularity) and whether reserved blocks apply to the non-root `user` UID running `qrexec-daemon` (note: ext4's 5% root-reserved space means non-root `user` hits `ENOSPC` even earlier while `root` daemons still run, making partial non-root writes to `60-registered-arguments.policy` hit before dom0 root services completely die). Verified in Python that `TextIOWrapper(BufferedWriter).write()` submits one 65,038-byte raw `write()` syscall when the buffer is empty, so normal writes without `ENOSPC` or signal are single-syscall on local filesystems.

### Decisive verification observation
- On a small loopback filesystem with ~16 KiB remaining free space (owned by the non-root test user), running `policy.RegisterArgument` with a valid 65,000-byte argument fails with `OSError: [Errno 28] No space left on device`, leaves a truncated line at the tail of `60-registered-arguments.policy`, and causes subsequent `FilePolicy()` loads to raise `PolicySyntaxError: wrong number of fields` (denying all qrexec calls even after space is freed).

### Duplicate check
- **New (not previously reported).** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `ADV:16-LOW-qrexec-policy-and-daemon-robustness` covered an interrupted save leaving a `!name` temporary file in `PolicyAdmin._common_replace()` (`qrexec/policy/admin.py:242-251`), not direct non-atomic append truncation in `policy.RegisterArgument`.
  - `QubesOS/qubes-issues#11378` / `QubesOS/qubes-core-qrexec#262` only add `Rule.from_line()` validation and still use `with open(str(POLICY_FILE), 'a') as file: file.write(rule)`.

### Comparison with `r43`
- **Present in `r43`, harder to hit:** `r43` uses the identical `open(str(POLICY_FILE), 'a')` + `file.write(rule)` at lines 137-147, but with `MAX_ARGUMENT_LEN = 64` a rule is ~100 bytes (rarely crossing a 4 KiB block boundary). In `r44`, a 65 KB rule spans ~16 blocks, greatly widening the `ENOSPC` partial-write window.

### Cross-repo variant check
- Checked `qubesidx.py similar 'r44:qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:main'` and `qubesidx.py query 'unbounded append to dom0 policy file or log file from qrexec service without size limit or atomic rename'`:
  - `qubes-core-qrexec/qrexec/policy/admin.py:PolicyAdmin._common_replace` (lines 242-251) already uses temp-file + `rename()` (though its `!` temp filename causes the separate `ADV:16-LOW` issue if left behind).
  - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:allow_usb_service` (lines 503-509) writes directly with `open(path, "x")` into `/run/qubes/policy.d` for a short ~60-byte line (dom0-internal; could fail transiently if `qrexec-policy-daemon` reads between `open()` and `write()`, though `IN_CREATE` sees a valid empty file and the single short `write()` is atomic).
  - `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:create_default_policy` (lines 39-41) is an unused legacy helper.

### Confidence
- **Medium.** The lack of atomic temp-file + `fsync` + `rename` and the permanent `PolicySyntaxError` failure mode on a truncated line are certain from source; confidence is medium rather than high because triggering a short `write(2)` requires hitting `ENOSPC` with partial free blocks (or mid-write interruption) rather than succeeding unconditionally on a healthy filesystem.

---

## LEAD Q44-G-0052-03 | qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:98 | Unhandled missing QREXEC_REQUESTED_TARGET and exit-code split silently leak qube-name and registered-argument existence

### Trust boundary and call chain
- **Trust boundary:** `USBVM -> dom0` (or `guest -> dom0` for any backend qube permitted `policy.RegisterArgument +<service> <backend> @anyvm allow target=dom0`).
- **Call chain:**
  1. Compromised `sys-usb` calls `policy.RegisterArgument+u2f.Authenticate` with an arbitrary guessed target qube name `<candidate>` and a fresh valid argument on stdin.
  2. `Request.__init__()` (`qubes-core-qrexec/qrexec/policy/parser.py:1042`) calls `IntendedTarget(target).verify(system_info=system_info)` (`parser.py:431-462`).
     - If `<candidate>` **does not exist** in `system_info["domains"]`, `verify()` rewrites it to `DefaultVM("@default")` (`parser.py:451-458`).
     - If `<candidate>` **exists** (running OR halted, non-dom0), `verify()` keeps `<candidate>`.
  3. Under Qubes Global Config's rule (`policy.RegisterArgument +u2f.Authenticate sys-usb @anyvm allow target=dom0`, `usb_devices.py:604-633`), `AnyVM.match()` (`parser.py:523-530`, `return not is_dom0(other)`) matches **both** existing non-dom0 qubes AND `@default`, and `Allow.__init__` defaults `notify=False` (`parser.py:1185`), so **no dom0 "Denied" desktop notification is displayed in either case**.
  4. `AllowResolution.execute()` (`parser.py:809-819`) returns `result=allow`, `target=dom0`, `requested_target=<candidate or @default>`.
  5. `handle_execute_service_child()` (`daemon/qrexec-daemon.c:1237-1249`) sets `type="keyword"` when `target_domain[0] == '@'` (`@default`) and `type="name"` otherwise; `exec_qubes_rpc2()` (`libqrexec/exec.c:140-145`) sets `QREXEC_REQUESTED_TARGET` **only** when `type == "name"` and sets `QREXEC_REQUESTED_TARGET_KEYWORD` when `type == "keyword"`.
  6. `policy.RegisterArgument:98` unconditionally indexes `os.environ['QREXEC_REQUESTED_TARGET']`, raising an unhandled `KeyError` (exit code `1`) for nonexistent qubes, while continuing and exiting `0` for existing qubes.
  7. `qrexec_process_io()` (`libqrexec/process_io.c:222-229`) sends the dom0 service exit code (`MSG_DATA_EXIT_CODE`) back to `sys-usb` over vchan.

### Vulnerable code and mechanics
```python
# qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:97-99
    backend = os.environ['QREXEC_REMOTE_DOMAIN']
    frontend = os.environ['QREXEC_REQUESTED_TARGET']
    rpcname = os.environ['QREXEC_SERVICE_ARGUMENT']
```

```python
# qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:130-137
    with _lock():
        # check if the argument isn't registered already
        policy = FilePolicy()
        for rule in policy.rules:
            if rule.service == rpcname and rule.argument == "+" + argument:
                die('%s: %s → %s %s argument failed: argument already registered',
                    rpcname, frontend, backend, argument)
```

Because `policy.RegisterArgument` runs under an `allow target=dom0` rule matching `@anyvm` (which includes `@default`) and exits `1` on missing `QREXEC_REQUESTED_TARGET` vs `0` when an existing qube name is supplied:
1. **Silent qube-name existence oracle (running and halted qubes):** For any guessed non-dom0 qube name `<candidate>` with a fresh argument, the caller receives exit code `0` if `<candidate>` exists in dom0 and exit code `1` if it does not (and `126` for `dom0`), with **zero dom0 desktop notifications** (unlike `qubes.Notifications`, where probing an existing qube triggers `deny` with `notify=True` and pops up a visible "Denied" alert in dom0). Note that `QSB-099` explicitly includes customized qube names and service arguments in the confidentiality impact of `policy.RegisterArgument` leaks.
2. **Registered-argument existence oracle:** By supplying its own qube name (which always exists and matches `@anyvm`) and candidate argument strings, the permitted backend receives exit code `1` if `rpcname +<arg>` already appears in any policy file (including manual admin rules in `30-user.policy` or rules registered by a previous disposable `sys-usb` instance or another backend) and exit code `0` otherwise.

### Preconditions and unverified assumptions
- **Preconditions:** Requires a `policy.RegisterArgument +<service> <backend> @anyvm allow target=dom0` rule (standard Global Config U2F/CTAP rule in `usb_devices.py:604-633`, denied by default). The attacker must guess candidate qube names (dictionary/prefix probing); each confirmed hit appends one rule to `60-registered-arguments.policy` (invisible on screen, though logged to `policy-register.log` and `60-registered-arguments.policy`), while misses only log a Python `KeyError` traceback to `/var/log/qubes/qrexec.<backend>.log`.
- **Unverified assumptions:** None on the code path; note that `qrexec-daemon-common.c:478` sets `req.stderr_fd = -1`, so Python tracebacks are not returned to the guest — the leak channel is strictly the returned exit code (`0` vs `1`) from `libqrexec/process_io.c:226` (plus minor timing differences if probing with an already-registered argument).

### Decisive verification observation
- Under `policy.RegisterArgument +u2f.Authenticate backend @anyvm allow target=dom0`, invoking `policy.RegisterArgument+u2f.Authenticate` from `backend` with a fresh valid argument and target set to an existing (even halted) qube returns exit code `0` with no dom0 notification, whereas targeting a nonexistent qube name returns exit code `1` (with a `KeyError: 'QREXEC_REQUESTED_TARGET'` traceback in `qrexec.<backend>.log`) and no dom0 notification.

### Duplicate check
- **New (not previously reported for `policy.RegisterArgument`).** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `ADV:04-LOW-qubes-mcp-qube-name-probes` discussed noisy (`exit 126` with "Denied" notification) qube-name probing via `qubes.Notifications` and `qubes.GetDate` against `qubes-mcp`'s isolation promise, not `policy.RegisterArgument`'s silent `0`/`1` oracle.
  - Neither `QSB-099` nor `QubesOS/qubes-issues#11378` / `#262` mentions `QREXEC_REQUESTED_TARGET` `KeyError` or qube-name/argument existence probing.

### Comparison with `r43`
- **Identical in `r43`:** Lines 97-99 and 130-137 of `r43` (`qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument`) are byte-for-byte identical to `r44`.

### Cross-repo variant check
- Ran `qubesidx.py query 'QREXEC_REQUESTED_TARGET environment variable KeyError or missing target existence check' -k 10` and grepped `QREXEC_REQUESTED_TARGET` across all of `r44`.
- Checked all other `QREXEC_REQUESTED_TARGET` consumers in `r44`:
  - `qubes-core-admin/qubes-rpc/admin.vm.Console` (lines 4, 13) and `qubes-core-admin/qubes-rpc/admin.vm.volume.Import` (lines 51, 103): Admin API services restricted to privileged management/GUI domains, not permitted with `@anyvm allow target=dom0` to untrusted VMs.
  - `qubes-core-admin/qvm-tools/qvm-console-dispvm`: dom0 CLI tool, not a VM-callable RPC.
  - `qubes-core-qrexec/lib/qubes-rpc-multiplexer` and `libqrexec/exec.c`: transport plumbing setting the env var.

### Confidence
- **Medium.** The silent `0` vs `1` exit-code distinction is 100% verified from source (`parser.py:451-458`, `qrexec-daemon.c:1237-1244`, `exec.c:140-145`, `process_io.c:226`, `policy.RegisterArgument:98`), while real-world severity is moderate/low because it only tests guessed names (does not dump unlisted names) and requires `policy.RegisterArgument` to be enabled.

---

## LEAD Q44-G-0052-04 | qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:99 | Unvalidated QREXEC_SERVICE_ARGUMENT allows writing malformed policy rules that break qrexec policy loading system-wide

### Trust boundary and call chain
- **Trust boundary:** `guest -> dom0` (any qube granted a wildcard `policy.RegisterArgument * <backend> @anyvm allow target=dom0` rule).
- **Call chain:**
  1. Caller invokes `policy.RegisterArgument+foo+bar` (or `policy.RegisterArgument` with empty argument, which `daemon/qrexec-daemon.c:1230` turns into `policy.RegisterArgument+`).
  2. `daemon/qrexec-daemon.c:1432-1445` runs `sanitize_name(service_name, "+")`, which **preserves `+`** inside the service argument.
  3. `libqrexec/exec.c:154-156` sets `QREXEC_SERVICE_ARGUMENT` to everything after the first `+` (`"foo+bar"` or `""`).
  4. `policy.RegisterArgument:99` reads `rpcname = os.environ['QREXEC_SERVICE_ARGUMENT']` and lines 138-147 format and append `{service} +{argument} {frontend} {backend} allow\n` to `/etc/qubes/policy.d/60-registered-arguments.policy` without validating `rpcname` or parsing the resulting line via `Rule.from_line()`.
  5. On the next policy reload, `FilePolicy()` -> `Rule.from_line()` -> `validate_service_and_argument()` (`qrexec/policy/parser.py:171-180,1530-1535`) raises `PolicySyntaxError` (`service 'foo+bar' contains invalid characters: ('+',)` or `wrong number of fields`), causing `qrexec-policy-daemon` (`qrexec/tools/qrexec_policy_exec.py:372-374`) to return `result=deny` for every qrexec call system-wide until fixed in dom0.

### Vulnerable code and mechanics
```python
# qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:99
    rpcname = os.environ['QREXEC_SERVICE_ARGUMENT']
```

```python
# qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:137-147
        with open(str(POLICY_FILE), 'a') as file:
            rule = POLICY_RULE.format(
                service=rpcname,
                argument=argument,
                frontend=frontend,
                backend=backend)
            logging.warning('%s: %s → %s %s argument allowed',
                rpcname, frontend, backend, argument)
            logging.debug('%s: %s → %s %s adding rule %r',
                rpcname, frontend, backend, rule)
            file.write(rule)
```

Because `rpcname` is never checked against `validate_service_and_argument(..., disallowed="+")` or `Rule.from_line()`, an empty `rpcname` produces a 4-field rule (` +ARG frontend backend allow`) and a `rpcname` containing `+` produces an invalid service token (`foo+bar +ARG frontend backend allow`), both of which make `FilePolicy()` fail globally with `PolicySyntaxError`.

### Preconditions and unverified assumptions
- **Preconditions:** Not reachable under default Qubes OS policy (`90-default.policy:14-15` denies `policy.RegisterArgument *`) and **not** reachable under Qubes Global Config's documented single-service rule (`policy.RegisterArgument +u2f.Authenticate ...`), because qrexec policy matches the exact argument `+u2f.Authenticate` and refuses `+u2f.Authenticate+x` or `+`. Triggering requires a misconfigured wildcard rule (`policy.RegisterArgument * <backend> ...`), which `90-default.policy:13` explicitly warns against and `marmarek` noted on `qubes-issues#11378` is already dangerous because it allows registering arguments for arbitrary services such as `qubes.VMShell`.
- **Unverified assumptions:** None; already verified live in `QubesOS/qubes-issues#11378`.

### Decisive verification observation
- Under `policy.RegisterArgument * backend @anyvm allow target=dom0`, invoking `policy.RegisterArgument+test.Service+x` (or `policy.RegisterArgument`) with valid stdin writes an unparseable line to `60-registered-arguments.policy` and returns exit 0, after which `FilePolicy()` raises `PolicySyntaxError` and subsequent `qubes.GetDate` calls return `Request refused` (exit 126).

### Duplicate check
- **Already reported (open, unmerged).** Tracked in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/docs/submissions.md`:
  - Issue: `QubesOS/qubes-issues#11378` (`[bug:low]`, OPEN).
  - Fix PR: `QubesOS/qubes-core-qrexec#262` (`[bug:low]`, OPEN — adds `Rule.from_line()` validation before opening `POLICY_FILE`; not yet merged in `r44` or `r43`).

### Comparison with `r43`
- **Identical in `r43`:** Lines 99 and 137-147 are identical in `/srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument`.

### Cross-repo variant check
- Ran `qubesidx.py query 'write qrexec policy rule without Rule.from_line validation PolicySyntaxError' -k 10`.
- Checked top hits:
  - `qubes-core-qrexec/qrexec/policy/admin.py:PolicyAdmin._validate` (lines 325-333): validates all `policy.Replace`/`Remove` changes with `ValidateParser` before writing.
  - `qubes-core-qrexec/qrexec/policy/admin.py:PolicyAdmin.policy_get_files` (lines 280-288): explicitly calls `get_invalid_characters(arg, disallowed="+")` to reject `+` in service names.
  - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:allow_usb_service` (lines 496-513): writes a hardcoded service name `qubes.USB` with dom0-validated `port_id`/VM names, not guest-chosen service names.

### Confidence
- **High** for the code defect itself (directly visible in `r44` and `r43` and already reproduced in `qubes-issues#11378`), with low security priority due to the misconfigured wildcard policy precondition.
