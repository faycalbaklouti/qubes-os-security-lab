# EXP-U36 Finding 06: `qubes.Log` (`vm-log.c`) `file://` back end splices concurrent senders mid-line and returns `OK` on `ENOSPC`, and `syslog` back end shares one journald rate-limit scope across senders and broadcasts `<0>` to `logvm` terminals (`[bug:mid]`, tracker-only)

## Summary

`qubes-rpc/vm-log.c` (318 lines on `QubesOS/qubes-core-agent-linux` `main` `573c5c057134`, packaged as `/usr/lib/qubes/vm-log` -> `/etc/qubes-rpc/qubes.Log`) is memory-safe and sanitizes control/invalid-UTF-8 characters cleanly (0 sanitizer reports and 0 unprintable outputs across 3,986 ASan+UBSan runs and 33,631 output lines in `asan/harness-output.txt`), and shipped R4.4 default policy currently denies `qubes.Log` for all qubes (`logs/l0_probe.py.log`).

However, when `qubes.Log` is enabled for multiple sender qubes logging into a shared `logvm` (its intended `sys-log` deployment), four live defects affect log integrity and availability:

1. **Concurrent `file://` mid-line splicing (`qubes-rpc/vm-log.c:132,169`, `logs/l3c_log_rest.py.log` section `2`, `logs/l2_log_flood.py.log` section `B`):**
   - `open_log_backend()` disables stdio buffering with `setbuf(f, NULL)` (`vm-log.c:132`), and `write_log()` calls `fprintf(backend.handle.file, "%s <%d> %s\n", vm, prio, msg)` (`vm-log.c:169`). With `setbuf(f, NULL)`, glibc issues multiple `write()` syscalls per `fprintf` format segment rather than a single atomic `O_APPEND` `write()` of the formatted line.
   - Live (`l3c_log_rest.py.log`): while `work-test` sent 16,994 lines of 3,950 `'A'`s (`oks=16995`) and `sender2` sent 150 numbered lines (`oks=151`), **40 of `sender2`'s 150 lines (`26.7%`) were spliced mid-line into `work-test`'s lines** (for example line 493: `'...AAAAAAAAAAAAAAAAAAAAsender2 <6> S2-SEQ-0047-END\n'`), hiding `sender2`'s prefix from `^sender2 ` log parsers while corrupting `work-test`'s entry.

2. **Silent 100% log loss with false `OK\n` replies on `file://` `ENOSPC` and unbounded disk growth (`qubes-rpc/vm-log.c:169,289-292`, `logs/l3c_log_rest.py.log` section `3`, `logs/l2_log_flood.py.log` section `B`):**
   - `file://` writes grow without rotation or quota (~24 MB/s in `l2_log_flood.py.log`: 603 MB in 25 s, filling a default 2 GiB `/rw` private volume in ~85 s).
   - `write_log()` ignores the return value of `fprintf()`, and `handle_untrusted()` unconditionally prints `OK\n` (`vm-log.c:291`). Live at 0 bytes free on `/rw` (`l3c_log_rest.py.log` section `3`), both `work-test` and `sender2` received `OK | OK | OK | rc=0`, while `enospc2.log` remained **0 bytes** and journald recorded **0 lines** (no `syslog` fallback on write error).

3. **Cross-qube log suppression in default `syslog` (journald) back end via shared systemd scope (`logs/l2_log_flood.py.log` section `A`):**
   - Every `qubes.Log` qrexec invocation runs as `uid=1000` inside the same systemd scope (`session-1.scope`) in `logvm`. `systemd-journald` enforces `RateLimitIntervalSec` / `RateLimitBurst` per cgroup/unit, not per `SYSLOG_IDENTIFIER`.
   - Live (`l2_log_flood.py.log`): when `work-test` flooded 103,027 lines in 25 s, `systemd-journald` logged `Suppressed 68169 messages from session-1.scope` and **dropped 39 of 150 lines (`26%`, sequence `105..143`) sent by innocent `sender2`**, while `vm-log` still returned `OK\n` (`OK-replies=151`) to `sender2`.

4. **Unrestricted `LOG_EMERG` (`<0>`) terminal wall broadcasts in `logvm` and relative `file://` paths (`qubes-rpc/vm-log.c:36-45,67-73,119-121`, `logs/l1_log_identity.py.log`):**
   - Any allowed sender passing `<0>` (`<8>`, `<16>`, etc., `pri % 8 == 0` -> `LOG_EMERG`) triggers `systemd-journald` wall broadcasts to every open terminal in `logvm` (`Broadcast message from systemd-journald@logvm ... qubes.Log(work-test)[984]: <0>priority 0 line`).
   - `file://` accepts relative paths (`file://relative.log` opens `/home/user/relative.log` relative to `qrexec-agent`'s working directory rather than requiring an absolute path `path[0] == '/'`).

## Threat-model classification

- **Non-security / opt-in receiver bug and defense-in-depth hardening (`bug:mid`, `tracker-only`):** `qubes.Log` is completely disabled in default R4.4 policy (`deny` for all qubes, no sender daemon or `sys-log` formula shipped yet). Framed honestly as `bug:mid` (`tracker-only`) rather than a security advisory on an unwired work-in-progress service, while documenting the multi-sender integrity (`file://` splicing, false `OK` on `ENOSPC`, shared-cgroup journald rate-limit suppression) and `<0>` wall-spam fixes needed before `sys-log` is enabled by default.

## Duplicate check

Checked `/srv/qubes-lab/tracker/docs/submissions.md`, `JUDGE-QUEUE`, `GITHUB-SNAPSHOT/INDEX.json`, `EXP-U12/covered-clean.md`, and upstream `qubes-core-agent-linux` PRs (`#634`, `#650`) and `qubes-linux-utils#152`: none of these four runtime issues are reported or open upstream.

## Evidence & reproduction

- Evidence tier: **live nested Qubes OS R4.4 lab** (`u36` on `aws4`, KSM on at L0, dom0 `boot_id=dd0eb0cf-7552-4e84-ad92-4d162043bd03`).
- Scripts and traces: `poc/l1_log_identity.py`, `poc/l1_log_identity.py.log`, `poc/l2_log_flood.py`, `poc/l2_log_flood.py.log`, `poc/l3c_log_rest.py`, `poc/l3c_log_rest.py.log`.
- Fix specification: `patch/PATCH-SPEC.md`.
