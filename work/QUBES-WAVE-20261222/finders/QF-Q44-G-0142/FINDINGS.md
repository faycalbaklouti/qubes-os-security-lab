# Security Audit Findings — Chunk Q44-G-0142

## LEAD Q44-G-0142-01 | qubes-core-admin/qvm-tools/qvm-sync-clock:44 | Compromised clockvm can hang dom0 qvm-sync-clock indefinitely and leak qrexec-client processes and Xen grant pages

- **Trust boundary & call chain**:
  - Boundary: `NetVM / clockvm (sys-net) -> dom0 (root)`.
  - Call chain: dom0 periodic cron / resume / root CLI `/usr/bin/qvm-sync-clock` -> `qvm-sync-clock:main()` (`qubes-core-admin/qvm-tools/qvm-sync-clock:28-82`) -> `clockvm.run_service('qubes.GetDate+nanoseconds')` (`qvm-sync-clock:44`) -> `QubesLocal.run_service()` (`qubesadmin/app.py:885-989`, defaulting `stdin=PIPE, stdout=PIPE, stderr=PIPE`) -> `qrexec-client -d <clockvm> ... DEFAULT:QUBESRPC qubes.GetDate+nanoseconds dom0` (`qubes-core-qrexec/daemon/qrexec-client.c:366-423`) -> `qubes.GetDate` inside `clockvm` (`sys-net` by default).

- **Attacker control, vulnerable code, and failure mode**:
  - A compromised `clockvm` (default `sys-net`) controls the `qubes.GetDate+nanoseconds` service process: its stdout bytes, stderr bytes, and exit timing.
  - Vulnerable code (`qubes-core-admin/qvm-tools/qvm-sync-clock:44-45`):
    ```python
        with clockvm.run_service('qubes.GetDate+nanoseconds') as p:
            untrusted_date_out = p.stdout.read(36)
    ```
  - What goes wrong:
    1. `p.stdout.read(36)` has no timeout; if `clockvm` accepts the service call and sends fewer than 36 bytes without closing stdout, `qvm-sync-clock` blocks forever.
    2. Even if `clockvm` sends 36 bytes, exiting the `with` context invokes `subprocess.Popen.__exit__()`, which calls `p.wait()` with no timeout; if `clockvm` keeps `qubes.GetDate` running without exiting (ignoring SIGPIPE), `qvm-sync-clock` blocks forever.
    3. `QubesLocal.run_service()` (`qubesadmin/app.py:981`) opens `stderr=subprocess.PIPE` by default, and `qvm-sync-clock` never reads `p.stderr`. If `clockvm` writes more than the Linux pipe buffer (~64 KiB) to stderr before writing 36 bytes to stdout, `qrexec-client` blocks in `write_all(2, buf, hdr.len)` (`qubes-core-qrexec/libqrexec/remote.c:118`), deadlocking `qvm-sync-clock`.
    4. Each hung invocation keeps a root `qvm-sync-clock` process, a `qrexec-client` process, and a 2x64 KiB vchan server in dom0 (33 `xen_gntalloc` grant pages against dom0's default 1024-page limit). Repeated periodic invocations stall dom0 clock synchronization permanently and contribute to exhausting dom0's grant pool (blocking new dom0 qrexec calls and VM starts), compounding the sibling unbounded wait in `qubes-rpc/qubes.GetDate:50`.

- **Preconditions & unverified assumptions**:
  - Preconditions under Qubes OS defaults: `clockvm` is set to `sys-net` by default and runs with network/hardware exposure; no non-default configuration is required beyond `clockvm` being compromised (or its `qubes.GetDate` hanging).
  - Unverified assumption in this source-only review: exact dom0 cron cadence in `qubes-core-admin-linux` (not in the `r44` repo set) determines how rapidly cron alone accumulates hung `qvm-sync-clock` calls versus the `@anyvm`-callable `qubes-rpc/qubes.GetDate` path.

- **Decisive verification observation**:
  - Configure a test `clockvm` whose `qubes.GetDate` either (a) stays open without writing, (b) writes a valid 36-byte UTC timestamp and stays open without exiting, or (c) writes >64 KiB to stderr before writing stdout. Run `/usr/bin/qvm-sync-clock` in dom0 under a bounded wall-clock observation window (e.g., 40 s): on unmodified code, `qvm-sync-clock` does not exit and leaves a live `qrexec-client -d <clockvm> ... qubes.GetDate+nanoseconds` process (and its vchan grants) running in dom0; with a bounded timeout and cleanup, `qvm-sync-clock` terminates the child, exits non-zero within the timeout, and leaves zero `qrexec-client` processes behind.

- **Duplicate check**:
  - **Already reported (open, unfixed in `r44` and `r43`)**: tracked in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` as `QubesOS/qubes-issues#11373` ("Unanswered time requests to the clock qube leave processes running in dom0"), open PR `QubesOS/qubes-core-admin#1016` ("Stop waiting for a clockvm that never answers [bug:mid]"), and `ADV:61-MEDIUM-core-qubes-getdate-gntalloc-backup-usb-proxy-qvc-and-aem`. Neither `r44` nor `r43` has merged PR #1016 yet.

- **Parity with `r43`**:
  - Identical: `diff -u /srv/lanes/qubeswave/trees/r43/qubes-core-admin/qvm-tools/qvm-sync-clock /srv/lanes/qubeswave/trees/r44/qubes-core-admin/qvm-tools/qvm-sync-clock` returned exit code `0` (zero differences).

- **Cross-repo variant check**:
  - `qubesidx.py similar -k 10 'r44:qubes-core-admin/qvm-tools/qvm-sync-clock:main'`:
    - `qubes-core-admin/qubes-rpc/qubes.GetDate:main` (`27-50`, score `0.8705`) — **affected sibling** (calls `p = clockvm.run_service("qubes.GetDate" + arg, ...); p.wait()` at lines 49-50 with no timeout, reachable from `@anyvm` per `90-default.policy:35`; also covered by `#11373`/`#1016`).
    - `qubes-core-agent-linux/qubes-rpc/qubes-sync-clock:main` (`26-63`, score `0.8946`) and `qubes-core-agent-linux/qubes-rpc/qvm-sync-clock:<script-main>` (`22-23`, score `0.7992`) — **affected guest-side sibling** (`sys.stdin.buffer.read(36)` with no timeout, so a stalling `clockvm` forwarded through dom0's `qubes.GetDate` also stalls guest `qubes-sync-time.service`).
    - `qubes-core-agent-linux/qubes-rpc/qubes.GetDate:<script-main>` (`20-24`, score `0.6991`) — local `date -u` provider inside `clockvm`.
    - `qubes-core-agent-linux/qubes-rpc/qubes.SetDateTime:<script-main>` (`5-11`, score `0.6962`) — guest service reading from dom0.
  - `qubesidx.py query --tree r44 -k 10 'run_service stdout read wait without timeout hang stalled vm'`:
    - Checked `qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.run_service` (`2250-2325`) & `run_service_for_stdio` (`2327-2356`), `qubes-core-admin/qubes/vm/adminvm.py:AdminVM.run_service` (`329-389`), `qubes-core-admin/qubes/api/internal.py:331,434` (uses `asyncio.wait_for(p.wait(), qubes.config.suspend_timeout)`, bounded wait though without killing on timeout; separate chunk), and `qubes-core-admin/qubes/vm/dispvm.py:DispVM.wait_operational_preload` (`648-694`).

- **Confidence**:
  - `high` — directly proven by source inspection of `qvm-sync-clock:44-45`, `qubesadmin/app.py:979-989`, and `libqrexec/remote.c:118`, and corroborated by live test logs already recorded in the tracker for `#1016`/`#11373`.

---

## LEAD Q44-G-0142-02 | qubes-core-admin/qvm-tools/qvm-sync-clock:69 | Unbounded backward/far-future clock jump from clockvm persists to dom0 hardware RTC and stalls temporary firewall rule expiration

- **Trust boundary & call chain**:
  - Boundary: `NetVM / clockvm (sys-net) -> dom0 (root) -> hardware RTC & sys-firewall (via qubesd firewall expiry)`.
  - Call chain: dom0 periodic cron / resume / root CLI `/usr/bin/qvm-sync-clock` -> `qvm-sync-clock:main()` (`qubes-core-admin/qvm-tools/qvm-sync-clock:44-78`) -> reads `untrusted_date_out` from `clockvm` (`sys-net`) -> validates only `> b'2022-07-10T17:08:31'` -> `date -u -I<ns|seconds> -s <date_out[:-1]>` (`qvm-sync-clock:74-76`) -> `/sbin/hwclock --systohc` (`qvm-sync-clock:77-78`). Downstream dom0 enforcement: `qubes/firewall.py:Expire.expired` (`qubes-core-admin/qubes/firewall.py:242-244`) and `Firewall._expire_rules()` / `save()` (`qubes-core-admin/qubes/firewall.py:510-561`).

- **Attacker control, vulnerable code, and failure mode**:
  - A compromised `clockvm` (default `sys-net` — or an unauthenticated NTP MitM if `clockvm` steps its clock via `chronyd`/`ntpdate`) controls the timestamp string returned by `qubes.GetDate+nanoseconds`.
  - Vulnerable code (`qubes-core-admin/qvm-tools/qvm-sync-clock:68-78`):
    ```python
        # this time is arbitrary, something better should be used instead
        if untrusted_date_out[:19] <= b'2022-07-10T17:08:31':
            sys.stderr.write('Received a date older than this program, aborting!\n')
            sys.exit(1)
        date_out = untrusted_date_out
        try:
            subprocess.check_call([b'date', b'-u', b'-I' + precision, b'-s',
                                   date_out[:-1]],
                stdout=subprocess.DEVNULL)
            subprocess.check_call([b'/sbin/hwclock', b'--systohc'],
                stdout=subprocess.DEVNULL)
    ```
  - What goes wrong:
    1. The only range check is a hardcoded 4-year-stale lower bound (`2022-07-10T17:08:31`), with **no monotonic/backward-step limit** against dom0's current clock and **no upper bound** (GNU `date` parses dates up to `9999-12-31T23:59:59,999999999+00:00`, verified read-only with `date -u -Ins -d`).
    2. **Multi-year backward jump (`2022-07-10T17:08:32+00:00`)**: `qvm-sync-clock` sets dom0's `CLOCK_REALTIME` back >4 years and writes that timestamp into the hardware RTC via `/sbin/hwclock --systohc`, so it persists across reboots. In dom0 `qubesd`, temporary firewall rules (`expire=<unix_epoch>`, such as Qubes Manager's "Allow full access for 5 min") check `self.datetime < datetime.datetime.now()` (`qubes/firewall.py:243-244`) and reschedule `loop.call_later((nearest_expire - datetime.datetime.now()).total_seconds(), self._expire_rules)` (`qubes/firewall.py:559-560`). When dom0's clock jumps back to 2022-07-10 before the timer fires (or across a `qubesd` restart/reboot), `_expire_rules()` evaluates `expired` as `False` and keeps the temporary firewall opening active for >4 years instead of 5 minutes, even though `sys-net` sits outside `sys-firewall` and is not supposed to extend downstream AppVM firewall openings. Backward rollback also weakens GPG key expiration checks in dom0 (`qubes-dom0-update`) and TLS/repository `Valid-Until` checks in syncing qubes.
    3. **Far-future jump (e.g., `2099-12-31T23:59:59+00:00` or `2261-12-31T23:59:59+00:00`)**: `qvm-sync-clock` jumps dom0 decades/centuries forward and persists it to hardware RTC via `/sbin/hwclock --systohc`. Even after rebooting or disconnecting a malicious `sys-net`, TLS certificates, GPG keys, and signed repository metadata appear expired across dom0 and every non-Whonix qube syncing from `dom0`/`clockvm`, causing persistent system-wide DoS until manually repaired.

- **Preconditions & unverified assumptions**:
  - Preconditions under Qubes OS defaults: `clockvm` defaults to `sys-net` and dom0 runs `qvm-sync-clock` periodically; firewall-expiration extension requires an AppVM to have an active temporary expiring firewall rule (`expire=...`) at or before the rollback.
  - Caveat / architectural context: in Qubes OS, `clockvm` is inherently trusted to supply accurate time within normal drift, and `qvm-sync-clock` intentionally allows forward recovery from a dead/reset CMOS RTC (tested in `qubes/tests/integ/vm_qrexec_gui.py:625` by stepping from `2001-01-01`). However, rolling dom0 back years behind its already-known time or jumping decades/centuries ahead and immediately writing that untrusted timestamp to the hardware RTC goes beyond RTC recovery.
  - Unverified assumption in this source-only review: exact kernel `clock_settime` ceiling (`KTIME_SEC_MAX` around year 2262) and UEFI/CMOS RTC year-range handling in `hwclock --systohc` on bare-metal Qubes dom0 for years >2099 (dates like `2099-12-31` are well within 64-bit `ktime_t` and standard RTC ranges).

- **Decisive verification observation**:
  - With a test `clockvm` returning `2022-07-10T17:08:32+00:00\n` (and separately `2099-12-31T23:59:59+00:00\n`), add a 5-minute temporary `action=accept expire=<now+300>` firewall rule to a test AppVM, run `qvm-sync-clock` in dom0, and observe: (1) `qvm-sync-clock` exits 0 and both dom0 `date -u` and `hwclock --show` reflect `2022-07-10` (or `2099-12-31`), and (2) after 5+ minutes of elapsed real time (and after restarting `qubesd`), `qvm-firewall <appvm> list` still retains the un-expired `action=accept` rule.

- **Duplicate check**:
  - **New**: checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`61-MEDIUM`, `qubes-issues#11373`, `qubes-core-admin#1016`, and `05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md`). Existing firewall-expiry advisories cover `qubesd` restarts dropping timer scheduling, and `#11373`/`#1016` cover only indefinite hang/timeout — neither reports unbounded clock rollback/far-future jumps or RTC persistence in `qvm-sync-clock`.

- **Parity with `r43`**:
  - Identical: `diff -u` between `r43` and `r44` `qubes-core-admin/qvm-tools/qvm-sync-clock` shows zero differences.

- **Cross-repo variant check**:
  - `qubesidx.py similar -k 10 'r44:qubes-core-admin/qvm-tools/qvm-sync-clock:main'`:
    - `qubes-core-agent-linux/qubes-rpc/qubes-sync-clock:main` (`26-63`, score `0.8946`) — **affected sibling**: duplicates the exact `<= b'2022-07-10T17:08:31'` lower bound with no upper/step bound (line 52) when setting guest clocks in all non-Whonix qubes (without `hwclock --systohc`).
    - `qubes-core-admin/qubes-rpc/qubes.GetDate:main` (`27-50`, score `0.8705`) — **passthrough amplifier**: forwards `clockvm` output verbatim to requesting qubes without range validation.
    - `qubes-core-agent-linux/qubes-rpc/qubes.SetDateTime:<script-main>` (`5-11`, score `0.6962`) — accepts dom0-provided timestamps directly without bounds (trusts dom0).
  - `qubesidx.py query --tree r44 -k 10 'set system date clock from untrusted clockvm GetDate hwclock'`:
    - Returned the same clock-sync family (`qubes-core-admin/qvm-tools/qvm-sync-clock:main`, `qubes-core-agent-linux/qubes-rpc/qubes-sync-clock:main`, `qubes-core-admin/qubes-rpc/qubes.GetDate:main`, `qubes-core-agent-linux/qubes-rpc/qvm-sync-clock:<script-main>`); no other dom0 `hwclock` callers exist in `r44`.

- **Confidence**:
  - `medium` — the missing upper bound, 4-year-stale static floor, immediate hardware RTC write (`hwclock --systohc`), and wall-clock dependency of `qubes/firewall.py:243-244, 559` are directly proven in source, while severity depends on Qubes maintainers' threat-model boundary for how much time accuracy `clockvm` (`sys-net`) is trusted with (and normal RTC-recovery requirements when dom0's CMOS battery fails).
